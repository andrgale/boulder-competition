import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  devicesForProfiles,
  loadNotificationTexts,
  loadTeamTitle,
  normalizeLocale,
  sendPush,
  textFor,
} from "../_shared/push.ts";

/**
 * Invio notifiche push (stessa struttura di cycling_administration).
 *
 * 1) Notifiche parametrizzate
 *      notificationCode -> notifications.codice
 *      competitionId    -> facoltativo: solo gli iscritti a quella gara
 *                          (altrimenti tutti gli atleti)
 *    Testo da notifications / notifications_translation nella lingua di
 *    user_devices.language_code (fallback su notifications.notifica).
 *    Titolo: parametri_team.denominazione.
 *
 * 2) Messaggio libero agli atleti selezionati (gestionale, menu Notifiche)
 *      profileIds -> profiles.id (solo profili con ruolo athlete)
 *      textIt     -> testo italiano (obbligatorio)
 *      textEn     -> testo inglese (facoltativo: se vuoto si usa l'italiano)
 *    Ogni invio è registrato in member_push_log. La risposta include
 *    unreachableProfileIds: gli atleti senza nessun dispositivo registrato.
 *
 * 3) Notifiche gara (gestionale, menu Notifiche gara, pagina
 *    /push-notification: funzionalità originale di Boulder Competition)
 *      type   -> competition_open | competition_closed |
 *                competition_qualificated (finalisti)
 *      titleIt / bodyIt / titleEn / bodyEn
 *      turn   -> first | second (obbligatorio se la gara è a turni, tranne
 *                che per i finalisti)
 *    Destinatari: iscritti della gara aperta (o del turno), oppure i primi
 *    nr_finalisti uomini e donne della classifica di qualificazione.
 *    Titolo e testo nella lingua del dispositivo (IT, altrimenti EN).
 *
 * In tutte (tranne la 3) dryRun = true non invia e restituisce solo i
 * destinatari.
 */
type CodeRequestBody = {
  notificationCode: string;
  competitionId?: string;
  dryRun?: boolean;
};

type AthletesRequestBody = {
  profileIds: string[];
  textIt?: string;
  textEn?: string;
  dryRun?: boolean;
};

type CompetitionNotificationType =
  | "competition_open"
  | "competition_closed"
  | "competition_qualificated";

type CompetitionRequestBody = {
  type: CompetitionNotificationType;
  titleIt: string;
  bodyIt: string;
  titleEn: string;
  bodyEn: string;
  turn?: "first" | "second";
};

const COMPETITION_TYPES = [
  "competition_open",
  "competition_closed",
  "competition_qualificated",
];

/** Lunghezza massima del testo di un messaggio libero. */
const MAX_TEXT_LENGTH = 500;

/** Lunghezza minima del testo italiano (deve coincidere con l'app). */
const MIN_MEMBERS_TEXT_LENGTH = 10;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const adminClient = createClient(supabaseUrl, serviceRoleKey);

/** Permessi che possono inviare le notifiche parametrizzate (oltre all'admin). */
const CODE_SENDER_PERMISSIONS = [
  "competition.write", // gare: apertura / chiusura iscrizioni
  "notifiche.atleti.write",
];

/** Permessi che possono inviare messaggi agli atleti selezionati. */
const ATHLETES_SENDER_PERMISSIONS = [
  "notifiche.atleti.write", // gestionale: menu Notifiche
];

// deno-lint-ignore no-explicit-any
async function isAllowed(userClient: any, permissions: string[]): Promise<boolean> {
  const { data: isAdmin } = await userClient.rpc("has_role", { role_code: "admin" });
  if (isAdmin === true) return true;
  for (const permission of permissions) {
    const { data } = await userClient.rpc(
      "has_permission",
      { permission_code: permission },
    );
    if (data === true) return true;
  }
  return false;
}

/** Profili con il ruolo athlete (tutti, o solo quelli indicati). */
async function athleteProfileIds(only?: string[]): Promise<string[]> {
  const { data: role, error: roleError } = await adminClient
    .from("roles")
    .select("id")
    .eq("code", "athlete")
    .maybeSingle();
  if (roleError) throw roleError;
  if (!role) return [];

  const ids = new Set<string>();
  if (only) {
    for (let i = 0; i < only.length; i += 100) {
      const { data, error } = await adminClient
        .from("user_roles")
        .select("profile_id")
        .eq("role_id", role.id)
        .in("profile_id", only.slice(i, i + 100));
      if (error) throw error;
      for (const r of data ?? []) ids.add(r.profile_id as string);
    }
  } else {
    const { data, error } = await adminClient
      .from("user_roles")
      .select("profile_id")
      .eq("role_id", role.id);
    if (error) throw error;
    for (const r of data ?? []) ids.add(r.profile_id as string);
  }
  return [...ids];
}

/** Atleti iscritti a una gara (registrations.profile_id). */
async function competitionProfileIds(competitionId: string): Promise<string[]> {
  const { data, error } = await adminClient
    .from("registrations")
    .select("profile_id")
    .eq("competition_id", competitionId);
  if (error) throw error;
  return [...new Set(
    (data ?? [])
      .map((r) => r.profile_id as string | null)
      .filter((id): id is string => Boolean(id)),
  )];
}

/** Messaggio libero agli atleti selezionati. */
async function handleAthletesMessage(
  userId: string,
  body: AthletesRequestBody,
): Promise<Response> {
  const requested = [...new Set(
    (Array.isArray(body.profileIds) ? body.profileIds : [])
      .filter((id): id is string => typeof id === "string" && id.trim() !== "")
      .map((id) => id.trim()),
  )];
  if (requested.length === 0) throw new Error("profileIds is required");

  const profileIds = await athleteProfileIds(requested);
  const recipients = profileIds.length;

  // ── Atleti raggiungibili: profilo -> utente -> almeno un dispositivo ──
  const authUserByProfile = new Map<string, string>();
  for (let i = 0; i < profileIds.length; i += 100) {
    const { data, error } = await adminClient
      .from("profiles")
      .select("id, auth_user_id")
      .in("id", profileIds.slice(i, i + 100));
    if (error) throw error;
    for (const p of data ?? []) {
      if (p.auth_user_id) authUserByProfile.set(p.id as string, p.auth_user_id as string);
    }
  }
  const authUserIds = [...new Set(authUserByProfile.values())];
  const usersWithDevice = new Set<string>();
  for (let i = 0; i < authUserIds.length; i += 100) {
    const { data, error } = await adminClient
      .from("user_devices")
      .select("auth_user_id")
      .in("auth_user_id", authUserIds.slice(i, i + 100));
    if (error) throw error;
    for (const d of data ?? []) usersWithDevice.add(d.auth_user_id as string);
  }
  const unreachableProfileIds = profileIds.filter((id) => {
    const authUserId = authUserByProfile.get(id);
    return !authUserId || !usersWithDevice.has(authUserId);
  });

  const devices = await devicesForProfiles(adminClient, profileIds);

  if (body.dryRun) {
    return jsonResponse({
      recipients,
      devices: devices.length,
      unreachableProfileIds,
    });
  }

  const textIt = body.textIt?.trim() ?? "";
  const textEn = body.textEn?.trim() ?? "";
  if (textIt.length < MIN_MEMBERS_TEXT_LENGTH) {
    throw new Error(`textIt is too short (min ${MIN_MEMBERS_TEXT_LENGTH})`);
  }
  if (textIt.length > MAX_TEXT_LENGTH || textEn.length > MAX_TEXT_LENGTH) {
    throw new Error(`Text too long (max ${MAX_TEXT_LENGTH})`);
  }

  const title = await loadTeamTitle(adminClient);
  const sent = await sendPush(adminClient, {
    devices,
    title,
    // italiano ai dispositivi in italiano, inglese (se c'è) agli altri
    body: (device) =>
      normalizeLocale(device.language_code) === "it" || !textEn ? textIt : textEn,
    data: { type: "athletes_message" },
  });

  const { error: logError } = await adminClient.from("member_push_log").insert({
    text_it: textIt,
    text_en: textEn || null,
    profile_ids: profileIds,
    recipients,
    devices: devices.length,
    sent,
    created_by: userId,
  });
  if (logError) console.error("member_push_log insert failed:", logError);

  return jsonResponse({
    recipients,
    devices: devices.length,
    sent,
    unreachableProfileIds,
  });
}

/** Notifiche gara: iscritti della gara aperta, del turno o finalisti. */
async function handleCompetitionMessage(body: CompetitionRequestBody): Promise<Response> {
  const { type, titleIt, bodyIt, titleEn, bodyEn, turn } = body;
  if (
    !titleIt?.trim() || !bodyIt?.trim() || !titleEn?.trim() || !bodyEn?.trim()
  ) {
    throw new Error("type, titleIt, bodyIt, titleEn and bodyEn are required");
  }
  const { data: competition, error: competitionError } = await adminClient
    .from("competitions")
    .select("id, nr_finalisti, is_turn")
    .eq("fl_gara_chiusa", false)
    .order("dt_gara", { ascending: true })
    .limit(1)
    .maybeSingle();
  if (competitionError) throw competitionError;
  if (!competition) throw new Error("No open competition found");
  if (
    competition.is_turn &&
    type !== "competition_qualificated" &&
    turn !== "first" &&
    turn !== "second"
  ) {
    throw new Error("turn is required for this notification");
  }

  let registrationQuery = adminClient.from("registrations").select("profile_id");
  if (type === "competition_qualificated") {
    const { data: rankings, error: rankingError } = await adminClient
      .from("v_registration_rankings_qualificazione")
      .select("registration_id, sesso")
      .eq("competition_id", competition.id)
      .order("punteggio_totale", { ascending: false });
    if (rankingError) throw rankingError;
    const registrationIds = [
      ...(rankings ?? []).filter((row) => row.sesso === "M")
        .slice(0, competition.nr_finalisti ?? 0),
      ...(rankings ?? []).filter((row) => row.sesso === "F")
        .slice(0, competition.nr_finalisti ?? 0),
    ].map((row) => row.registration_id);
    if (registrationIds.length === 0) return jsonResponse({ sent: 0 });
    registrationQuery = registrationQuery.in("id", registrationIds);
  } else {
    registrationQuery = registrationQuery.eq("competition_id", competition.id);
    if (competition.is_turn) {
      registrationQuery = registrationQuery.eq(
        turn === "first" ? "is_first_turn" : "is_second_turn",
        true,
      );
    }
  }

  const { data: registrations, error: registrationError } = await registrationQuery;
  if (registrationError) throw registrationError;
  const profileIds = [...new Set(
    (registrations ?? [])
      .map((registration) => registration.profile_id as string | null)
      .filter((profileId): profileId is string => Boolean(profileId)),
  )];
  const devices = await devicesForProfiles(adminClient, profileIds);

  // Titolo e testo nella lingua del dispositivo: un invio per lingua.
  const italian = devices.filter((d) => normalizeLocale(d.language_code) === "it");
  const others = devices.filter((d) => normalizeLocale(d.language_code) !== "it");
  const sentIt = await sendPush(adminClient, {
    devices: italian,
    title: titleIt.trim(),
    body: () => bodyIt.trim(),
    data: { type },
  });
  const sentEn = await sendPush(adminClient, {
    devices: others,
    title: titleEn.trim(),
    body: () => bodyEn.trim(),
    data: { type },
  });
  return jsonResponse({
    recipients: profileIds.length,
    devices: devices.length,
    sent: sentIt + sentEn,
  });
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authorization = request.headers.get("Authorization");
    if (!authorization) throw new Error("Missing authorization header");
    const userClient = createClient(
      supabaseUrl,
      Deno.env.get("SUPABASE_ANON_KEY")!,
      { global: { headers: { Authorization: authorization } } },
    );
    const { data: { user }, error: userError } = await userClient.auth.getUser();
    if (userError || !user) throw new Error("Unauthorized");

    const requestBody = await request.json();

    // ── Modalità 3: notifiche gara (pagina /push-notification) ─
    if (COMPETITION_TYPES.includes(requestBody?.type)) {
      if (!await isAllowed(userClient, ATHLETES_SENDER_PERMISSIONS)) {
        throw new Error("Forbidden");
      }
      return await handleCompetitionMessage(requestBody as CompetitionRequestBody);
    }

    // ── Modalità 2: messaggio agli atleti selezionati ─────────
    if (Array.isArray(requestBody?.profileIds)) {
      if (!await isAllowed(userClient, ATHLETES_SENDER_PERMISSIONS)) {
        throw new Error("Forbidden");
      }
      return await handleAthletesMessage(user.id, requestBody as AthletesRequestBody);
    }

    // ── Modalità 1: notifica parametrizzata ───────────────────
    if (!await isAllowed(userClient, CODE_SENDER_PERMISSIONS)) {
      throw new Error("Forbidden");
    }
    const body = requestBody as CodeRequestBody;
    if (typeof body?.notificationCode !== "string") {
      throw new Error("notificationCode is required");
    }

    const competitionId = typeof body.competitionId === "string"
      ? body.competitionId.trim()
      : "";
    const profileIds = competitionId
      ? await competitionProfileIds(competitionId)
      : await athleteProfileIds();
    const recipients = profileIds.length;
    const devices = await devicesForProfiles(adminClient, profileIds);

    if (body.dryRun) {
      return jsonResponse({ recipients, devices: devices.length });
    }

    const code = body.notificationCode.trim();
    if (!code) throw new Error("notificationCode is required");
    const texts = await loadNotificationTexts(adminClient, { codice: code });
    if (!texts) throw new Error(`Notification "${code}" not found`);
    const title = await loadTeamTitle(adminClient);

    const sent = await sendPush(adminClient, {
      devices,
      title,
      body: (device) => textFor(texts, device),
      data: {
        type: "notification_code",
        code,
        ...(competitionId ? { competition_id: competitionId } : {}),
      },
    });

    return jsonResponse({ recipients, devices: devices.length, sent });
  } catch (error) {
    console.error("send-push-notification error:", error);
    return jsonResponse({
      error: error instanceof Error ? error.message : JSON.stringify(error),
    }, 400);
  }
});
