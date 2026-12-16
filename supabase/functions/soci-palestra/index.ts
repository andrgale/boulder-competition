import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

/**
 * Soci della palestra (gym_administrator) da iscrivere alle gare.
 *
 * Fa da tramite verso la Edge Function cerca-soci del progetto della
 * palestra: id e segreto dell'integrazione restano nei secret di questo
 * progetto e non arrivano mai all'app. La palestra registra ogni ricerca
 * con l'email dell'organizzatore che l'ha fatta.
 *
 * Secret (supabase secrets set ...):
 *   GYM_SOCI_URL             https://<progetto-palestra>.supabase.co/functions/v1/cerca-soci
 *   GYM_SOCI_DISPOSITIVO_ID  id del dispositivo di tipo "Integrazione esterna"
 *   GYM_SOCI_SEGRETO         segreto dello stesso dispositivo
 * (gym_administrator: Configurazione -> Dispositivi -> pulsante con la chiave)
 *
 * Richieste (utente autenticato con il permesso soci.palestra.read o admin):
 *   { "azione": "stato" }                  -> { "configurata": true|false }
 *   { "azione": "cerca", "testo": "rossi" } -> { "soci": [ ... ] }
 */

const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
const gymUrl = (Deno.env.get("GYM_SOCI_URL") ?? "").trim();
const gymDeviceId = (Deno.env.get("GYM_SOCI_DISPOSITIVO_ID") ?? "").trim();
const gymSecret = (Deno.env.get("GYM_SOCI_SEGRETO") ?? "").trim();
const configured = gymUrl.startsWith("https://") && gymDeviceId !== "" && gymSecret !== "";

const PERMISSION = "soci.palestra.read";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const authorization = request.headers.get("Authorization");
  if (!authorization) return json({ error: "unauthorized" }, 401);
  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false },
  });
  const { data: { user }, error: userError } = await userClient.auth.getUser();
  if (userError || !user) return json({ error: "unauthorized" }, 401);

  const { data: isAdmin } = await userClient.rpc("has_role", { role_code: "admin" });
  let allowed = isAdmin === true;
  if (!allowed) {
    const { data } = await userClient.rpc("has_permission", { permission_code: PERMISSION });
    allowed = data === true;
  }
  if (!allowed) return json({ error: "forbidden" }, 403);

  let body: { azione?: string; testo?: string };
  try {
    body = await request.json();
  } catch {
    return json({ error: "bad_request" }, 400);
  }

  if (body.azione === "stato") return json({ configurata: configured });
  if (body.azione !== "cerca") return json({ error: "bad_request" }, 400);
  if (!configured) return json({ error: "not_configured" }, 503);

  const testo = String(body.testo ?? "").trim().slice(0, 100);
  if (testo.length < 2) return json({ soci: [] });

  let response: Response;
  try {
    response = await fetch(gymUrl, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-dispositivo-segreto": gymSecret,
      },
      body: JSON.stringify({
        dispositivo_id: gymDeviceId,
        testo,
        utente: user.email ?? user.id,
        limite: 20,
      }),
      signal: AbortSignal.timeout(15000),
    });
  } catch (error) {
    console.error("soci-palestra: palestra non raggiungibile", error);
    return json({ error: "gym_unreachable" }, 502);
  }

  if (response.status === 401) {
    console.error("soci-palestra: integrazione rifiutata dalla palestra (id o segreto)");
    return json({ error: "gym_unauthorized" }, 502);
  }
  if (!response.ok) {
    console.error("soci-palestra: risposta palestra", response.status, await response.text());
    return json({ error: "gym_error" }, 502);
  }
  const data = await response.json();
  return json({ soci: Array.isArray(data?.soci) ? data.soci : [] });
});
