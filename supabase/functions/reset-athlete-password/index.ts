import "jsr:@supabase/functions-js/edge-runtime.d.ts";

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// =========================================================
// reset-athlete-password
// =========================================================
//
// "Password dimenticata" della pagina athlete_login_page (utente NON
// autenticato, verify_jwt = false).
//
// Input (body JSON): { "email": "atleta@example.com", "language": "it" }
//
// Passi, tutti lato server (la password provvisoria non torna al client):
//   1. cerca il profilo con quell'email
//   2. limite: al massimo un reset ogni RESET_COOLDOWN_MINUTES per profilo
//   3. nuova password provvisoria in auth.users
//   4. profiles: psw_first_time = password provvisoria,
//      password_changed = false (al login viene chiesto di cambiarla)
//   5. mail configurate in parametri_mail per la funzionalità
//      PARAMETRI_MAIL_FUNCTION (tab Mail di parametri_mail_form_page,
//      es. template RESET_PASSWORD), inviate con send-template-email in
//      contesto service role, come send-birthday-emails
//   6. profiles.psw_reset_requested_at = now() solo se la mail è partita,
//      così se l'invio fallisce l'utente può riprovare subito
//
// Risposta: sempre { ok: true } se l'email non è registrata o se il limite
// non è trascorso, per non rivelare quali indirizzi sono registrati.

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

// Chiave della funzionalità in parametri_mail.pagina_function
// (ParametriDocFunctions.athleteLoginResetPassword).
const PARAMETRI_MAIL_FUNCTION = "athlete_login.reset_password";
const RESET_COOLDOWN_MINUTES = 10;
const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return jsonResponse({ error: "Metodo non consentito" }, 405);
  }

  try {
    const body = await req.json().catch(() => ({}));
    const email = String(body?.email ?? "").trim().toLowerCase();
    const language = String(body?.language ?? "it").trim() || "it";

    if (!EMAIL_PATTERN.test(email) || email.length > 254) {
      return jsonResponse({ error: "Email non valida" }, 400);
    }

    const db = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

    // ── 1. profilo ────────────────────────────────────────────
    const { data: profile, error: profileError } = await db
      .from("profiles")
      .select("id, auth_user_id, nome, cognome, email, psw_reset_requested_at")
      .ilike("email", escapeLike(email))
      .maybeSingle();

    if (profileError) throw new Error(`Lettura profilo: ${profileError.message}`);

    if (!profile?.auth_user_id) {
      console.log("reset-athlete-password: email non registrata");
      return jsonResponse({ ok: true }, 200);
    }

    // ── 2. limite di frequenza ────────────────────────────────
    const lastReset = profile.psw_reset_requested_at
      ? new Date(profile.psw_reset_requested_at).getTime()
      : 0;
    if (Date.now() - lastReset < RESET_COOLDOWN_MINUTES * 60 * 1000) {
      console.log(`reset-athlete-password: limite non trascorso (${profile.id})`);
      return jsonResponse({ ok: true }, 200);
    }

    // ── template da inviare (prima di toccare la password: senza mail
    //    configurate il reset lascerebbe l'utente senza credenziali) ──
    const { data: codeRows, error: codesError } = await db.rpc(
      "parametri_mail_codes",
      { p_pagina_function: PARAMETRI_MAIL_FUNCTION },
    );
    if (codesError) throw new Error(`Lettura parametri_mail: ${codesError.message}`);

    const templateCodes = ((codeRows ?? []) as { template_code: string | null }[])
      .map((row) => row.template_code?.trim() ?? "")
      .filter((code) => code.length > 0);

    if (templateCodes.length === 0) {
      throw new Error(
        `Nessuna mail attiva in parametri_mail per "${PARAMETRI_MAIL_FUNCTION}"`,
      );
    }

    // ── 3. nuova password in auth.users ───────────────────────
    const tempPassword = generateTempPassword();

    const { error: authError } = await db.auth.admin.updateUserById(
      profile.auth_user_id,
      { password: tempPassword },
    );
    if (authError) throw new Error(`Aggiornamento password: ${authError.message}`);

    // ── 4. profilo: password provvisoria da cambiare ──────────
    const { error: updateError } = await db
      .from("profiles")
      .update({ psw_first_time: tempPassword, password_changed: false })
      .eq("id", profile.id);
    if (updateError) throw new Error(`Aggiornamento profilo: ${updateError.message}`);

    // ── 5. mail da parametri_mail ─────────────────────────────
    const nome = (profile.nome ?? "").trim();
    const cognome = (profile.cognome ?? "").trim();

    const failures: string[] = [];
    for (const templateCode of templateCodes) {
      const mailResponse = await fetch(
        `${SUPABASE_URL}/functions/v1/send-template-email`,
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            Authorization: `Bearer ${SUPABASE_SERVICE_ROLE_KEY}`,
          },
          body: JSON.stringify({
            email: profile.email,
            toName: `${nome} ${cognome}`.trim(),
            templateCode,
            language,
            // Variabili calcolate da send-template-email dal profilo
            // (catalogo email_variabili); qui passa solo la password.
            context: { profile_id: profile.id },
            variables: { PASSWORD: tempPassword },
          }),
        },
      );
      if (!mailResponse.ok) {
        failures.push(`${templateCode}: ${await mailResponse.text()}`);
      }
    }

    // nessuna mail partita: errore (la password è comunque in psw_first_time)
    if (failures.length === templateCodes.length) {
      throw new Error(`Invio mail: ${failures.join(" | ")}`);
    }
    if (failures.length > 0) {
      console.error("reset-athlete-password, mail non inviate:", failures.join(" | "));
    }

    // ── 6. limite: parte solo da un reset andato a buon fine ──
    await db
      .from("profiles")
      .update({ psw_reset_requested_at: new Date().toISOString() })
      .eq("id", profile.id);

    return jsonResponse({ ok: true }, 200);
  } catch (err) {
    console.error("reset-athlete-password:", (err as Error).message);
    // dettaglio solo nei log: al client un messaggio generico
    return jsonResponse({ error: "Richiesta non completata" }, 500);
  }
});

function jsonResponse(payload: unknown, status: number): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

/** L'email va usata con ilike (confronto senza maiuscole): niente jolly. */
function escapeLike(value: string): string {
  return value.replace(/[\\%_]/g, (c) => `\\${c}`);
}

function generateTempPassword(length = 12): string {
  const chars = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789";
  // scarta i byte >= 232 (multiplo di 56) per una distribuzione uniforme
  const limit = 256 - (256 % chars.length);
  const result: string[] = [];
  while (result.length < length) {
    const bytes = new Uint8Array(length * 2);
    crypto.getRandomValues(bytes);
    for (const b of bytes) {
      if (b < limit && result.length < length) result.push(chars[b % chars.length]);
    }
  }
  return result.join("");
}
