// =============================================================================
// Funzioni condivise per l'invio delle notifiche push (FCM HTTP v1).
// Usate da send-push-notification.
// Le cartelle che iniziano con "_" non sono Edge Function: deploy-functions.sh
// le salta, vengono incluse nel bundle delle funzioni che le importano.
// =============================================================================
// deno-lint-ignore-file no-explicit-any
import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2";

const firebaseProjectId = Deno.env.get("FIREBASE_PROJECT_ID")!;
const firebaseClientEmail = Deno.env.get("FIREBASE_CLIENT_EMAIL")!;
const firebasePrivateKey = (Deno.env.get("FIREBASE_PRIVATE_KEY") ?? "")
  .replace(/\\n/g, "\n");

/** Deve coincidere con LocalNotificationService.channelId e l'AndroidManifest. */
export const ANDROID_CHANNEL_ID = "notifiche_club";

export type Device = { fcm_token: string; language_code: string | null };

export type NotificationTexts = {
  id: string;
  codice: string;
  /** Testo predefinito (fallback) */
  notifica: string;
  /** Traduzioni per locale a 2 lettere */
  byLocale: Map<string, string>;
};

/** Lingua normalizzata a 2 lettere minuscole (it, en, ...). */
export function normalizeLocale(languageCode: string | null | undefined): string {
  return (languageCode ?? "").trim().slice(0, 2).toLowerCase();
}

/** Testo nella lingua del dispositivo, con fallback sul testo predefinito. */
export function textFor(texts: NotificationTexts, device: Device): string {
  return texts.byLocale.get(normalizeLocale(device.language_code)) ?? texts.notifica;
}

/** Testo e traduzioni della notifica: per codice oppure per id. */
export async function loadNotificationTexts(
  db: SupabaseClient<any, any, any>,
  by: { codice: string } | { id: string },
): Promise<NotificationTexts | null> {
  let query = db.from("notifications").select("id, codice, notifica");
  query = "codice" in by ? query.eq("codice", by.codice) : query.eq("id", by.id);
  const { data: notification, error } = await query.maybeSingle();
  if (error) throw error;
  if (!notification) return null;

  const { data: translations, error: translationError } = await db
    .from("notifications_translation")
    .select("locale, notifiche")
    .eq("notifiche_id", notification.id);
  if (translationError) throw translationError;

  return {
    id: notification.id as string,
    codice: notification.codice as string,
    notifica: notification.notifica as string,
    byLocale: new Map(
      (translations ?? []).map((t: any) => [
        normalizeLocale(t.locale),
        t.notifiche as string,
      ]),
    ),
  };
}

/** Titolo delle notifiche: denominazione del team. */
export async function loadTeamTitle(
  db: SupabaseClient<any, any, any>,
): Promise<string> {
  const { data } = await db
    .from("parametri_team")
    .select("denominazione")
    .eq("singleton", true)
    .maybeSingle();
  return (data?.denominazione as string | undefined)?.trim() || "Notifica";
}

/** Dispositivi (user_devices) dei profili indicati. */
export async function devicesForProfiles(
  db: SupabaseClient<any, any, any>,
  profileIds: string[],
): Promise<Device[]> {
  // query .in() a blocchi: con molti atleti l'URL diventerebbe troppo lungo
  const chunk = 100;
  const authUserIds: string[] = [];
  for (let i = 0; i < profileIds.length; i += chunk) {
    const { data, error } = await db
      .from("profiles")
      .select("auth_user_id")
      .in("id", profileIds.slice(i, i + chunk));
    if (error) throw error;
    for (const p of data ?? []) {
      if (p.auth_user_id) authUserIds.push(p.auth_user_id as string);
    }
  }

  const devices: Device[] = [];
  for (let i = 0; i < authUserIds.length; i += chunk) {
    const { data, error } = await db
      .from("user_devices")
      .select("fcm_token, language_code")
      .in("auth_user_id", authUserIds.slice(i, i + chunk));
    if (error) throw error;
    devices.push(...((data ?? []) as Device[]));
  }
  return devices;
}

function base64Url(value: string | Uint8Array): string {
  const bytes = typeof value === "string" ? new TextEncoder().encode(value) : value;
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "");
}

let cachedToken: { value: string; expiresAt: number } | null = null;

/** Access token OAuth per FCM (riusato finché valido). */
async function createAccessToken(): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cachedToken && cachedToken.expiresAt - 60 > now) return cachedToken.value;

  const header = base64Url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = base64Url(JSON.stringify({
    iss: firebaseClientEmail,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const unsignedToken = `${header}.${claim}`;
  const pem = firebasePrivateKey
    .replace("-----BEGIN PRIVATE KEY-----", "")
    .replace("-----END PRIVATE KEY-----", "")
    .replace(/\s/g, "");
  const key = await crypto.subtle.importKey(
    "pkcs8",
    Uint8Array.from(atob(pem), (char) => char.charCodeAt(0)),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsignedToken),
  );
  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${unsignedToken}.${base64Url(new Uint8Array(signature))}`,
    }),
  });
  if (!response.ok) throw new Error(`Google OAuth failed: ${await response.text()}`);
  const value = (await response.json()).access_token as string;
  cachedToken = { value, expiresAt: now + 3600 };
  return value;
}

/**
 * Invia la notifica ai dispositivi (a blocchi da 50) e restituisce quante
 * sono state accettate da FCM. I token non più registrati vengono rimossi.
 */
export async function sendPush(
  db: SupabaseClient<any, any, any>,
  params: {
    devices: Device[];
    title: string;
    body: (device: Device) => string;
    data: Record<string, string>;
  },
): Promise<number> {
  if (params.devices.length === 0) return 0;
  const accessToken = await createAccessToken();
  let sent = 0;
  const chunkSize = 50;
  for (let i = 0; i < params.devices.length; i += chunkSize) {
    const chunk = params.devices.slice(i, i + chunkSize);
    const results = await Promise.all(chunk.map(async (device) => {
      const response = await fetch(
        `https://fcm.googleapis.com/v1/projects/${firebaseProjectId}/messages:send`,
        {
          method: "POST",
          headers: {
            "Authorization": `Bearer ${accessToken}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            message: {
              token: device.fcm_token,
              notification: { title: params.title, body: params.body(device) },
              data: params.data,
              // Android: canale ad alta importanza creato dall'app -> banner
              android: {
                priority: "HIGH",
                notification: { channel_id: ANDROID_CHANNEL_ID, sound: "default" },
              },
              apns: { payload: { aps: { sound: "default" } } },
              // Browser (versione web): icona dell'app nella notifica
              webpush: { notification: { icon: "/icons/Icon-192.png" } },
            },
          }),
        },
      );
      if (!response.ok) {
        console.error("FCM error:", response.status, await response.text());
        // Token non più registrato (app disinstallata, ecc.): lo rimuovo
        if (response.status === 404) {
          const { error } = await db
            .from("user_devices")
            .delete()
            .eq("fcm_token", device.fcm_token);
          if (error) console.error("Token cleanup failed:", error);
        }
      }
      return response.ok;
    }));
    sent += results.filter(Boolean).length;
  }
  return sent;
}
