import "jsr:@supabase/functions-js/edge-runtime.d.ts";

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import * as parse5 from "https://esm.sh/parse5@7";

// =========================================================
// CORS
// =========================================================

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-registration-token",
};

// =========================================================
// CONFIG
// =========================================================

const DEFAULT_LANGUAGE = "it";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

// Allegati
const MAX_ATTACHMENTS = 3;
const MAX_TOTAL_BYTES = 3 * 1024 * 1024; // 3 MB di file reali (prima del base64)
const ALLOWED_EXTENSIONS = new Set([
  "pdf",
  "png",
  "jpg",
  "jpeg",
  "docx",
  "xlsx",
  "txt",
  "ics",
]);

// =========================================================
// TIPI
// =========================================================

type EmailTemplate = {
  id: string;
  template_code: string;
  language: string;
  version: number;
  status: string;
  active: boolean;
  subject: string;
  html_body: string;
  is_default: boolean;
};

type VariableDefinition = {
  variable_code: string;
  data_type: "text" | "number" | "date" | "datetime" | "url" | "email";
  required: boolean;
  default_value: string | null;
  validation: Record<string, unknown>;
  // dal catalogo email_variabili (null se la variabile non è nel catalogo)
  catalog_max_length?: number | null;
};

// Riga del catalogo email_variabili.
type CatalogVariable = {
  codice: string;
  contesti: string[];
  fornita_dal_chiamante: boolean;
  resolver: string;
  rendering: string | null;
  max_length: number | null;
};

// Id di contesto passati dal chiamante: il servizio ricava da qui il valore
// delle variabili del catalogo.
type MailContext = {
  profile_id?: string;
  registration_id?: string;
  competition_id?: string;
};

type AttachmentInput = {
  name: string;
  content: string; // base64
};

// =========================================================
// ENTRYPOINT
// =========================================================
//
// Input atteso (body JSON):
// {
//   "email": "destinatario@example.com",   // obbligatorio: destinatario reale
//   "toName": "Mario Rossi",                // opzionale: nome mostrato nel campo "A:"
//   "templateCode": "REG_GARA",             // obbligatorio: codice template
//   "language": "it",                       // opzionale, default "it"
//   "tags": ["extra-tag"],                  // opzionale: tag aggiuntivi per Brevo
//   "context": {                            // consigliato: id da cui ricavare
//     "profile_id": "<uuid>",               // le variabili del catalogo
//     "registration_id": "<uuid>",          // email_variabili (tutti opzionali)
//     "competition_id": "<uuid>"            // (iscrizione -> gara e atleta)
//   },
//   "variables": {                          // solo variabili fornite dal
//     "PASSWORD": "..."                     // chiamante (es. PASSWORD); per i
//   },                                      // chiamanti non aggiornati: tutti i
//                                           // valori, come prima
//   "attachments": [                        // opzionale: max 3 file, 3 MB totali
//     { "name": "regolamento.pdf", "content": "<base64>" }
//   ]
// }
//
// Header opzionale "x-registration-token": usato SOLO nel flusso di
// auto-registrazione, quando non esiste ancora una sessione utente.
// In quel flusso gli allegati NON sono consentiti.
//
// Le variabili dichiarate dal template (email_template_variables) presenti
// nel catalogo email_variabili vengono calcolate qui dal "context". In
// Boulder Competition i valori passati dal chiamante in "variables" hanno la
// precedenza (template esistenti invariati): il calcolo riempie solo le
// variabili non passate. Le variabili fornite_dal_chiamante (PASSWORD)
// arrivano sempre in "variables".
// Chiavi non dichiarate vengono ignorate; variabili required mancanti
// generano errore.

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const body = await req.json();

    const {
      email,
      toName,
      templateCode,
      language,
      tags,
      variables,
      attachments,
      context,
    } = body as {
      email?: string;
      toName?: string;
      templateCode?: string;
      language?: string;
      tags?: string[];
      variables?: Record<string, unknown>;
      attachments?: unknown;
      context?: unknown;
    };

    let mailContext: MailContext;
    try {
      mailContext = parseContext(context);
    } catch (e) {
      return jsonResponse({ error: (e as Error).message }, 400);
    }
    const hasContext = Object.keys(mailContext).length > 0;

    if (!email) {
      return jsonResponse({ error: "email mancante" }, 400);
    }

    if (!templateCode?.trim()) {
      return jsonResponse({ error: "templateCode mancante" }, 400);
    }

    const resolvedTemplateCode = templateCode.trim();
    const resolvedLanguage = language?.trim() || DEFAULT_LANGUAGE;

    // Validazione allegati (facoltativi): errore del chiamante => 400
    let resolvedAttachments: AttachmentInput[];
    try {
      resolvedAttachments = validateAttachments(attachments);
    } catch (e) {
      return jsonResponse({ error: (e as Error).message }, 400);
    }

    // ── 1. Autenticazione e autorizzazione ─────────────────────────
    const authHeader = req.headers.get("authorization") ?? "";
    const jwt = authHeader.replace(/^Bearer\s+/i, "").trim();
    const registrationToken = req.headers.get("x-registration-token")?.trim();

    const isServiceContext = jwt === SUPABASE_SERVICE_ROLE_KEY;

    // Client con service role, usato per template/variabili e per la
    // validazione del token di registrazione (non richiede sessione utente).
    const db = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

    // Chi chiama: serve per autorizzare gli id del "context".
    let callerMode: "service" | "admin" | "self" | "token" = "service";
    let callerAuthUserId: string | null = null;

    if (!isServiceContext) {
      const requestedEmail = email.trim().toLowerCase();

      if (registrationToken) {
        // ── Percorso auto-registrazione: nessuna sessione utente ancora
        // attiva, autorizzazione basata su token monouso a scadenza breve.
        const { data: tokenRow, error: tokenError } = await db
          .from("email_send_tokens")
          .select("token, email, purpose, expires_at")
          .eq("token", registrationToken)
          .maybeSingle();

        if (tokenError) {
          throw new Error(`Errore validazione token: ${tokenError.message}`);
        }

        const isValid = tokenRow &&
          tokenRow.email.toLowerCase() === requestedEmail &&
          tokenRow.purpose === resolvedTemplateCode &&
          new Date(tokenRow.expires_at).getTime() > Date.now();

        if (!isValid) {
          return jsonResponse({
            error: "Token di registrazione non valido o scaduto",
          }, 401);
        }

        // Nessun allegato nel flusso senza sessione utente.
        if (resolvedAttachments.length > 0) {
          return jsonResponse({
            error: "Allegati non consentiti in questo flusso",
          }, 403);
        }

        // monouso: lo elimino subito dopo la validazione
        await db.from("email_send_tokens").delete().eq(
          "token",
          registrationToken,
        );
        callerMode = "token";
      } else {
        // ── Percorso utente autenticato (JWT di sessione) ──────────
        if (!jwt) {
          return jsonResponse({ error: "Autenticazione richiesta" }, 401);
        }

        // Client "come utente": necessario perché auth.uid() dentro
        // has_role() viene risolto dal JWT presente in questo client,
        // non dal client con service role.
        const supabaseAsUser = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
          global: { headers: { Authorization: `Bearer ${jwt}` } },
        });

        const { data: userData, error: userError } = await supabaseAsUser
          .auth.getUser(jwt);

        if (userError || !userData?.user) {
          return jsonResponse({ error: "Token non valido" }, 401);
        }

        const authEmail = userData.user.email?.trim().toLowerCase();
        const isSelf = authEmail === requestedEmail;
        callerAuthUserId = userData.user.id;

        // Il ruolo serve se la mail è per un altro indirizzo oppure se il
        // "context" contiene id da autorizzare.
        let isAdmin = false;
        if (!isSelf || hasContext) {
          const { data: adminRole, error: roleError } = await supabaseAsUser
            .rpc("has_role", { role_code: "admin" });

          if (roleError) {
            throw new Error(`Errore verifica ruolo: ${roleError.message}`);
          }
          isAdmin = adminRole === true;
        }

        if (!isSelf && !isAdmin) {
          return jsonResponse({
            error: "Non autorizzato a inviare mail per questo indirizzo",
          }, 403);
        }
        callerMode = isAdmin ? "admin" : "self";
      }
    }

    // ── 2. Caricamento template attivo (code + lingua, poi fallback default) ──
    const template = await loadActiveTemplate(
      db,
      resolvedTemplateCode,
      resolvedLanguage,
    );

    if (!template) {
      return jsonResponse({
        error:
          `Nessun template attivo trovato per "${resolvedTemplateCode}"`,
      }, 404);
    }

    // ── 3. Caricamento variabili dichiarate per il template ───────────
    const { data: variableRows, error: variablesError } = await db
      .from("email_template_variables")
      .select(
        "variable_code, data_type, required, default_value, validation",
      )
      .eq("template_id", template.id);

    if (variablesError) {
      throw new Error(
        `Errore caricamento variabili template: ${variablesError.message}`,
      );
    }

    const definitions: VariableDefinition[] = (variableRows ?? []).map(
      (row) => ({
        variable_code: row.variable_code,
        data_type: row.data_type,
        required: !!row.required,
        default_value: row.default_value,
        validation: (row.validation ?? {}) as Record<string, unknown>,
      }),
    );

    // ── 3b. Catalogo email_variabili per le variabili del template ──
    const catalog = await loadCatalog(
      db,
      definitions.map((d) => d.variable_code),
    );
    for (const def of definitions) {
      def.catalog_max_length = catalog.get(def.variable_code)?.max_length ?? null;
    }

    const definitionsByCode = new Map(
      definitions.map((d) => [d.variable_code, d]),
    );

    // ── 4. Valori delle variabili ──────────────────────────────────
    // Con "context": le variabili del catalogo sono calcolate qui (servizio
    // centralizzato), quelle fornite dal chiamante arrivano in "variables".
    // Senza "context": tutti i valori dal chiamante, come prima.
    let computed: Record<string, string> = {};
    if (hasContext) {
      const contextData = new ContextData(db, mailContext);
      try {
        await authorizeContext(
          db,
          contextData,
          callerMode,
          callerAuthUserId,
          email,
        );
      } catch (e) {
        return jsonResponse({ error: (e as Error).message }, 403);
      }
      computed = await computeCatalogValues(definitions, catalog, contextData);
    }
    const values = resolveValues(
      definitions,
      { ...computed, ...(variables ?? {}) },
      resolvedTemplateCode,
    );

    // Variabili impaginate come tabella del dettaglio ordine.
    const orderTableCodes = new Set<string>(
      [...catalog.values()]
        .filter((c) => c.rendering === "tabella_ordine")
        .map((c) => c.codice),
    );

    // ── 5. Sanitizzazione dell'HTML salvato ────────────────────────
    const sanitizedHtml = sanitizeHtml(template.html_body);

    // ── 6. Rendering: sostituzione token in testo/attributi ammessi ──
    const renderedHtml = renderHtml(
      sanitizedHtml,
      values,
      definitionsByCode,
      orderTableCodes,
    );
    const renderedSubject = renderSubject(template.subject, values);

    // ── 7. Invio a Brevo dell'HTML risultante (+ allegati se presenti) ──
    const resolvedTags = [resolvedTemplateCode, ...(tags ?? [])];

    await sendViaBrevo({
      toEmail: email,
      toName: toName?.trim() || " ",
      subject: renderedSubject,
      html: renderedHtml,
      tags: resolvedTags,
      attachments: resolvedAttachments,
    });

    return jsonResponse({ ok: true }, 200);
  } catch (err) {
    console.error("Errore invio mail da template:", (err as Error).message);
    return jsonResponse({ error: (err as Error).message }, 500);
  }
});

// =========================================================
// HELPERS - RESPONSE
// =========================================================

function jsonResponse(payload: unknown, status: number): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

// =========================================================
// ALLEGATI
// =========================================================

function validateAttachments(input: unknown): AttachmentInput[] {
  if (input === undefined || input === null) return [];

  if (!Array.isArray(input)) {
    throw new Error("attachments must be an array");
  }

  if (input.length > MAX_ATTACHMENTS) {
    throw new Error(`Too many attachments (max ${MAX_ATTACHMENTS})`);
  }

  let totalBytes = 0;

  const result = input.map((item) => {
    const name = String(item?.name ?? "").trim();
    const content = String(item?.content ?? "").trim();

    if (!/^[\w\-. ()]{1,100}$/.test(name)) {
      throw new Error(`Invalid attachment name: ${name}`);
    }

    const ext = name.split(".").pop()?.toLowerCase() ?? "";
    if (!ALLOWED_EXTENSIONS.has(ext)) {
      throw new Error(`Attachment type not allowed: .${ext}`);
    }

    if (!content || !/^[A-Za-z0-9+/]+={0,2}$/.test(content)) {
      throw new Error(`Invalid base64 content for ${name}`);
    }

    const padding = content.endsWith("==") ? 2 : content.endsWith("=") ? 1 : 0;
    totalBytes += Math.floor((content.length * 3) / 4) - padding;

    return { name, content };
  });

  if (totalBytes > MAX_TOTAL_BYTES) {
    throw new Error("Attachments exceed the maximum total size");
  }

  return result;
}

// =========================================================
// TEMPLATE LOADING
// =========================================================

async function loadActiveTemplate(
  // deno-lint-ignore no-explicit-any
  db: any,
  templateCode: string,
  language: string,
): Promise<EmailTemplate | null> {
  // Tentativo 1: versione attiva per code + lingua richiesta.
  const { data: exact, error: exactError } = await db
    .from("email_templates")
    .select(
      "id, template_code, language, version, status, active, subject, html_body, is_default",
    )
    .eq("template_code", templateCode)
    .eq("language", language)
    .eq("status", "active")
    .order("version", { ascending: false })
    .limit(1)
    .maybeSingle();

  if (exactError) {
    throw new Error(`Errore caricamento template: ${exactError.message}`);
  }

  if (exact) return exact as EmailTemplate;

  // Tentativo 2: fallback sulla versione attiva marcata come default.
  const { data: fallback, error: fallbackError } = await db
    .from("email_templates")
    .select(
      "id, template_code, language, version, status, active, subject, html_body, is_default",
    )
    .eq("template_code", templateCode)
    .eq("is_default", true)
    .eq("status", "active")
    .order("version", { ascending: false })
    .limit(1)
    .maybeSingle();

  if (fallbackError) {
    throw new Error(
      `Errore caricamento template di default: ${fallbackError.message}`,
    );
  }

  return (fallback as EmailTemplate) ?? null;
}

// =========================================================
// VALIDAZIONE E RENDERING VARIABILI
// =========================================================

const tokenPattern = /\{\{([A-Z][A-Z0-9_]*)\}\}/g;

function validateValue(
  def: VariableDefinition,
  raw: unknown,
  templateCode: string,
): string {
  if (typeof raw !== "string") {
    throw new Error(`${def.variable_code} must be a string`);
  }

  let value = raw.trim();

  if (def.data_type === "date") {
    value = formatItalianDate(value, def.variable_code);
  } else if (def.data_type === "datetime") {
    value = formatItalianDateTime(value, def.variable_code);
  }

  if (def.data_type === "number" && !Number.isFinite(Number(value))) {
    throw new Error(`${def.variable_code} must be a number`);
  }

  if (def.data_type === "email" && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value)) {
    throw new Error(`${def.variable_code} must be an email`);
  }

  if (def.data_type === "url") {
    const url = new URL(value);

    if (url.protocol !== "https:") {
      throw new Error(`${def.variable_code} accepts HTTPS URLs only`);
    }
  }

  const defaultMaxLength = def.catalog_max_length ??
    (templateCode === "RIC_ORDINE" && def.variable_code === "DETTAGLIO"
      ? 50000
      : 1000);
  const maxLength = Number(def.validation.maxLength ?? defaultMaxLength);
  if (value.length > maxLength) {
    throw new Error(`${def.variable_code} exceeds max length`);
  }

  return value;
}

function formatItalianDate(value: string, variableCode: string): string {
  // Accetta sia ISO yyyy-MM-dd (formato DB usuale), sia dd/MM/yyyy già
  // localizzato, validando in entrambi i casi che la data esista davvero.
  const isoMatch = value.match(/^(\d{4})-(\d{2})-(\d{2})$/);
  const italianMatch = value.match(/^(\d{2})\/(\d{2})\/(\d{4})$/);
  const year = Number(isoMatch?.[1] ?? italianMatch?.[3]);
  const month = Number(isoMatch?.[2] ?? italianMatch?.[2]);
  const day = Number(isoMatch?.[3] ?? italianMatch?.[1]);

  if ((!isoMatch && !italianMatch) || !isValidCalendarDate(year, month, day)) {
    throw new Error(`${variableCode} must be a valid date (yyyy-MM-dd)`);
  }

  return `${String(day).padStart(2, "0")}/${String(month).padStart(2, "0")}/` +
    String(year).padStart(4, "0");
}

function isValidCalendarDate(year: number, month: number, day: number): boolean {
  if (year < 1 || month < 1 || month > 12 || day < 1 || day > 31) return false;
  const date = new Date(0);
  date.setUTCHours(0, 0, 0, 0);
  date.setUTCFullYear(year, month - 1, day);
  return date.getUTCFullYear() === year &&
    date.getUTCMonth() === month - 1 &&
    date.getUTCDate() === day;
}

function formatItalianDateTime(value: string, variableCode: string): string {
  const date = new Date(value);
  if (!Number.isFinite(date.getTime())) {
    throw new Error(`${variableCode} must be a valid datetime`);
  }

  return new Intl.DateTimeFormat("it-IT", {
    day: "2-digit",
    month: "2-digit",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
    timeZone: "Europe/Rome",
  }).format(date);
}

function resolveValues(
  definitions: VariableDefinition[],
  input: Record<string, unknown>,
  templateCode: string,
): Record<string, string> {
  // Le chiavi in `input` non dichiarate dal template vengono ignorate
  // volutamente: il chiamante può passare un "paniere" con tutti i campi
  // potenzialmente disponibili, ed è il template a scegliere quali usare.
  // L'unico errore possibile è una variabile RICHIESTA dal template e
  // mancante (o vuota) in input.
  const values: Record<string, string> = {};

  for (const def of definitions) {
    const supplied = input[def.variable_code];
    const raw = supplied ?? def.default_value;

    if ((raw === null || raw === undefined || raw === "") && def.required) {
      throw new Error(`Missing required variable: ${def.variable_code}`);
    }

    if (raw !== null && raw !== undefined) {
      values[def.variable_code] = validateValue(def, raw, templateCode);
    }
  }

  return values;
}

// =========================================================
// SERVIZIO CENTRALIZZATO VARIABILI (catalogo email_variabili)
// =========================================================

const CONTEXT_KEYS = ["profile_id", "registration_id", "competition_id"];
const UUID_PATTERN =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function parseContext(input: unknown): MailContext {
  if (input === undefined || input === null) return {};
  if (typeof input !== "object" || Array.isArray(input)) {
    throw new Error("context deve essere un oggetto");
  }
  const result: Record<string, string> = {};
  for (const [key, value] of Object.entries(input as Record<string, unknown>)) {
    if (!CONTEXT_KEYS.includes(key)) {
      throw new Error(`context: chiave non ammessa ${key}`);
    }
    if (value === null || value === undefined || value === "") continue;
    if (typeof value !== "string" || !UUID_PATTERN.test(value)) {
      throw new Error(`context: ${key} deve essere un uuid`);
    }
    result[key] = value;
  }
  return result as MailContext;
}

async function loadCatalog(
  // deno-lint-ignore no-explicit-any
  db: any,
  codes: string[],
): Promise<Map<string, CatalogVariable>> {
  if (codes.length === 0) return new Map();
  const { data, error } = await db
    .from("email_variabili")
    .select("codice, contesti, fornita_dal_chiamante, resolver, rendering, max_length")
    .in("codice", codes)
    .eq("attivo", true);
  if (error) {
    throw new Error(`Errore caricamento catalogo variabili: ${error.message}`);
  }
  return new Map(
    ((data ?? []) as CatalogVariable[]).map((row) => [row.codice, row]),
  );
}

type ProfileRow = {
  id: string;
  email: string | null;
  nome: string | null;
  cognome: string | null;
};
type RegistrationRow = {
  id: string;
  competition_id: string;
  profile_id: string | null;
  nome: string | null;
  cognome: string | null;
  societa: string | null;
  pettorale: number | null;
  is_first_turn: boolean | null;
  is_second_turn: boolean | null;
  categories: { nome: string | null } | { nome: string | null }[] | null;
};
type CompetitionRow = {
  id: string;
  descrizione: string | null;
  dt_gara: string | null;
  is_turn: boolean | null;
};

/// Dati del contesto letti una volta sola e solo se servono. Dall'iscrizione
/// si ricavano la gara e il profilo dell'atleta.
class ContextData {
  // deno-lint-ignore no-explicit-any
  private cache = new Map<string, Promise<any>>();

  constructor(
    // deno-lint-ignore no-explicit-any
    private db: any,
    readonly context: MailContext,
  ) {}

  private once<T>(key: string, load: () => Promise<T>): Promise<T> {
    if (!this.cache.has(key)) this.cache.set(key, load());
    return this.cache.get(key)!;
  }

  // deno-lint-ignore no-explicit-any
  private async single(query: any, what: string): Promise<any> {
    const { data, error } = await query.maybeSingle();
    if (error) throw new Error(`Errore lettura ${what}: ${error.message}`);
    return data;
  }

  registration(): Promise<RegistrationRow | null> {
    return this.once("registration", async () => {
      const id = this.context.registration_id;
      if (!id) return null;
      return await this.single(
        this.db.from("registrations")
          .select(
            "id, competition_id, profile_id, nome, cognome, societa, pettorale, " +
              "is_first_turn, is_second_turn, categories(nome)",
          )
          .eq("id", id),
        "iscrizione",
      );
    });
  }

  competition(): Promise<CompetitionRow | null> {
    return this.once("competition", async () => {
      const id = this.context.competition_id ??
        (await this.registration())?.competition_id;
      if (!id) return null;
      return await this.single(
        this.db.from("competitions")
          .select("id, descrizione, dt_gara, is_turn").eq("id", id),
        "gara",
      );
    });
  }

  profile(): Promise<ProfileRow | null> {
    return this.once("profile", async () => {
      const id = this.context.profile_id ??
        (await this.registration())?.profile_id;
      if (!id) return null;
      return await this.single(
        this.db.from("profiles").select("id, email, nome, cognome").eq("id", id),
        "profilo",
      );
    });
  }

  senderName(): Promise<string | null> {
    return this.once("sender", async () => {
      const row = await this.single(
        this.db.from("parametri_team").select("sender_name").eq("singleton", true),
        "parametri team",
      );
      return row?.sender_name ?? null;
    });
  }
}

/// Un utente che non è amministratore può usare nel contesto solo dati
/// suoi (profilo, iscrizioni); la gara è un dato pubblico. Nell'auto-
/// registrazione solo il profilo con l'email del token.
async function authorizeContext(
  // deno-lint-ignore no-explicit-any
  db: any,
  data: ContextData,
  callerMode: "service" | "admin" | "self" | "token",
  callerAuthUserId: string | null,
  requestedEmail: string,
): Promise<void> {
  if (callerMode === "service" || callerMode === "admin") return;

  const context = data.context;
  if (callerMode === "token") {
    const onlyProfile = Object.keys(context).every((key) => key === "profile_id");
    const profile = await data.profile();
    if (
      !onlyProfile || !profile ||
      profile.email?.trim().toLowerCase() !== requestedEmail.trim().toLowerCase()
    ) {
      throw new Error("Contesto non consentito in questo flusso");
    }
    return;
  }

  // callerMode === "self": profilo e iscrizione devono essere del chiamante.
  const { data: own, error } = await db
    .from("profiles").select("id").eq("auth_user_id", callerAuthUserId)
    .maybeSingle();
  if (error || !own) throw new Error("Profilo del chiamante non trovato");
  const ownProfileId = own.id as string;

  if (context.profile_id && context.profile_id !== ownProfileId) {
    throw new Error("Contesto non consentito: profilo di un altro utente");
  }
  if (context.registration_id) {
    const registration = await data.registration();
    if (!registration || registration.profile_id !== ownProfileId) {
      throw new Error("Contesto non consentito: iscrizione di un altro atleta");
    }
  }
}

function dateOnly(value: string | null | undefined): string | null {
  return value ? String(value).slice(0, 10) : null;
}

function formatDateIt(value: string | null | undefined): string | null {
  const d = dateOnly(value);
  const m = d?.match(/^(\d{4})-(\d{2})-(\d{2})$/);
  return m ? `${m[3]}/${m[2]}/${m[1]}` : null;
}

function turnoOf(registration: RegistrationRow | null): string | null {
  if (!registration) return null;
  if (registration.is_first_turn) return "Primo turno";
  if (registration.is_second_turn) return "Secondo turno";
  return null;
}

/// Calcolo del valore di una variabile del catalogo (chiave "resolver").
/// null = valore non disponibile nel contesto (vale il valore predefinito).
async function resolveCatalogValue(
  resolver: string,
  data: ContextData,
): Promise<string | null> {
  switch (resolver) {
    case "atleta_nome": {
      const reg = await data.registration();
      return reg?.nome ?? (await data.profile())?.nome ?? null;
    }
    case "atleta_cognome": {
      const reg = await data.registration();
      return reg?.cognome ?? (await data.profile())?.cognome ?? null;
    }
    case "atleta_nome_completo": {
      const source = (await data.registration()) ?? (await data.profile());
      if (!source) return null;
      const full = `${source.nome ?? ""} ${source.cognome ?? ""}`.trim();
      return full || null;
    }
    case "iscrizione_societa":
      return (await data.registration())?.societa ?? null;
    case "iscrizione_pettorale": {
      const value = (await data.registration())?.pettorale;
      return value == null ? null : String(value);
    }
    case "iscrizione_categoria": {
      const cat = (await data.registration())?.categories;
      const row = Array.isArray(cat) ? cat[0] : cat;
      return row?.nome ?? null;
    }
    case "iscrizione_turno":
      return turnoOf(await data.registration());
    case "gara_descrizione":
      return (await data.competition())?.descrizione ?? null;
    case "gara_data":
      return dateOnly((await data.competition())?.dt_gara);
    case "gara_riepilogo": {
      const competition = await data.competition();
      if (!competition) return null;
      const parts = [
        competition.descrizione,
        formatDateIt(competition.dt_gara),
        turnoOf(await data.registration()),
      ].filter((p) => p && String(p).trim() !== "");
      return parts.length === 0 ? null : parts.join(" — ");
    }
    case "team_sender_name":
      return await data.senderName();
    default:
      throw new Error(`Calcolo non implementato per la variabile: ${resolver}`);
  }
}

/// Valori delle variabili del template calcolate dal servizio: solo quelle
/// del catalogo non fornite dal chiamante.
async function computeCatalogValues(
  definitions: VariableDefinition[],
  catalog: Map<string, CatalogVariable>,
  data: ContextData,
): Promise<Record<string, string>> {
  const values: Record<string, string> = {};
  for (const def of definitions) {
    const entry = catalog.get(def.variable_code);
    if (!entry || entry.fornita_dal_chiamante) continue;
    const value = await resolveCatalogValue(entry.resolver, data);
    if (value !== null && value !== undefined) values[def.variable_code] = value;
  }
  return values;
}

function renderSubject(
  subject: string,
  values: Record<string, string>,
): string {
  const rendered = subject.replace(tokenPattern, (_, code) => {
    if (!(code in values)) throw new Error(`Missing variable: ${code}`);
    return values[code];
  });

  // Evita header injection SMTP.
  if (/[\r\n]/.test(rendered)) {
    throw new Error("Invalid subject");
  }

  return rendered;
}

function renderHtml(
  sanitizedHtml: string,
  values: Record<string, string>,
  definitions: Map<string, VariableDefinition>,
  orderTableCodes: Set<string>,
): string {
  const document = parse5.parseFragment(sanitizedHtml);
  const detailFragments = new Map<string, string>();

  visitNodes(document, (node) => {
    // Token nei testi: i normali valori restano testo e parse5 li sottopone
    // a escaping. DETTAGLIO è invece JSON renderizzato qui come tabella con
    // markup controllato e celle sottoposte a escaping esplicito.
    if (node.nodeName === "#text") {
      node.value = node.value.replace(tokenPattern, (_: string, code: string) => {
        if (!(code in values)) throw new Error(`Missing variable: ${code}`);
        if (!orderTableCodes.has(code)) return values[code];

        const marker = `CODICE_DETTAGLIO_${crypto.randomUUID()}_FINE`;
        detailFragments.set(marker, renderOrderDetailTable(values[code]));
        return marker;
      });
    }

    // Token negli attributi: ammetti solo l'intero valore {{VARIABLE}}.
    for (const attribute of node.attrs ?? []) {
      const match = attribute.value.match(/^\{\{([A-Z][A-Z0-9_]*)\}\}$/);

      if (!match) continue;

      const code = match[1];
      const definition = definitions.get(code);

      if (!definition || !(code in values)) {
        throw new Error(`Missing or unknown variable: ${code}`);
      }

      if (attribute.name.startsWith("on") || attribute.name === "style") {
        throw new Error(`Dynamic value forbidden in ${attribute.name}`);
      }

      if (
        ["href", "src"].includes(attribute.name) &&
        definition.data_type !== "url"
      ) {
        throw new Error(`${code} must be URL type in ${attribute.name}`);
      }

      attribute.value = values[code];
    }
  });

  let html = parse5.serialize(document);
  for (const [marker, fragment] of detailFragments) {
    html = html.replace(marker, fragment);
  }
  return html;
}

type OrderDetailRow = {
  immagine: unknown;
  descrizione: unknown;
  tipo: unknown;
  stagione: unknown;
  taglia: unknown;
  quantita: unknown;
  prezzo_unitario: unknown;
  totale_riga: unknown;
};

function escapeHtml(value: unknown): string {
  return String(value ?? "").replace(/[&<>"']/g, (character) => ({
    "&": "&amp;",
    "<": "&lt;",
    ">": "&gt;",
    '"': "&quot;",
    "'": "&#39;",
  })[character]!);
}

function renderOrderDetailTable(raw: string): string {
  let rows: unknown;
  try {
    rows = JSON.parse(raw);
  } catch {
    throw new Error("DETTAGLIO deve contenere un array JSON valido");
  }
  if (!Array.isArray(rows) || rows.length === 0 || rows.length > 200) {
    throw new Error("DETTAGLIO deve contenere da 1 a 200 righe");
  }

  const body = (rows as OrderDetailRow[]).map((row) => {
    if (!row || typeof row !== "object") {
      throw new Error("Riga DETTAGLIO non valida");
    }
    const imageUrl = String(row.immagine ?? "").trim();
    let imageCell = "";
    if (imageUrl) {
      let parsedUrl: URL;
      try {
        parsedUrl = new URL(imageUrl);
      } catch {
        throw new Error("URL immagine non valido nel dettaglio ordine");
      }
      if (parsedUrl.protocol !== "https:") {
        throw new Error("Le immagini del dettaglio ordine devono usare HTTPS");
      }
      imageCell = `<img src="${escapeHtml(imageUrl)}" alt="" width="64" style="display:block;width:64px;height:auto;max-height:64px;object-fit:contain"/>`;
    }
    return `<tr><td>${imageCell}</td><td>${escapeHtml(row.descrizione)}</td><td>${escapeHtml(row.tipo)}</td><td>${escapeHtml(row.stagione)}</td><td>${escapeHtml(row.taglia)}</td><td style="text-align:right">${escapeHtml(row.quantita)}</td><td style="text-align:right">€ ${escapeHtml(row.prezzo_unitario)}</td><td style="text-align:right">€ ${escapeHtml(row.totale_riga)}</td></tr>`;
  }).join("");

  return `<table border="1" cellpadding="6" cellspacing="0" style="border-collapse:collapse;width:100%;font-family:Arial,sans-serif;font-size:13px"><thead><tr><th>Immagine</th><th>Articolo</th><th>Tipo</th><th>Stagione</th><th>Taglia</th><th>Quantità</th><th>Prezzo unitario</th><th>Totale</th></tr></thead><tbody>${body}</tbody></table>`;
}

// deno-lint-ignore no-explicit-any
function visitNodes(node: any, callback: (node: any) => void) {
  callback(node);
  if (node.childNodes) {
    for (const child of node.childNodes) {
      visitNodes(child, callback);
    }
  }
}

// =========================================================
// SANITIZZAZIONE HTML (allowlist)
// =========================================================

const ALLOWED_TAGS = new Set([
  "p",
  "br",
  "hr",
  "strong",
  "b",
  "em",
  "i",
  "u",
  "span",
  "div",
  "ul",
  "ol",
  "li",
  "a",
  "img",
  "h1",
  "h2",
  "h3",
  "h4",
  "blockquote",
  "table",
  "thead",
  "tbody",
  "tr",
  "td",
  "th",
]);

const ALLOWED_ATTRS: Record<string, Set<string>> = {
  a: new Set(["href", "target", "rel", "title", "style"]),
  img: new Set(["src", "alt", "width", "height", "style"]),
  span: new Set(["style"]),
  div: new Set(["style"]),
  p: new Set(["style"]),
  table: new Set(["style", "width", "cellpadding", "cellspacing", "border"]),
  td: new Set(["style", "colspan", "rowspan", "align"]),
  th: new Set(["style", "colspan", "rowspan", "align"]),
  // L'editor dei template mette colore, sfondo, carattere e dimensione anche
  // sul grassetto/corsivo/sottolineato (es. <strong style="...">) e
  // l'allineamento su titoli ed elenchi (es. <h2 style="text-align:center">):
  // senza questi attributi lo stile spariva al momento dell'invio.
  // Lo stile resta comunque filtrato (niente url(), expression(), javascript:).
  strong: new Set(["style"]),
  b: new Set(["style"]),
  em: new Set(["style"]),
  i: new Set(["style"]),
  u: new Set(["style"]),
  h1: new Set(["style"]),
  h2: new Set(["style"]),
  h3: new Set(["style"]),
  h4: new Set(["style"]),
  ul: new Set(["style"]),
  ol: new Set(["style"]),
  li: new Set(["style"]),
  blockquote: new Set(["style"]),
};

// Sul link sono ammessi solo gli stili dei bottoni della mail (editor dei
// template): ogni altra proprietà viene tolta.
const LINK_STYLE_PROPERTIES = new Set([
  "display",
  "padding",
  "color",
  "background-color",
  "border-radius",
  "text-decoration",
  "font-weight",
  "font-family",
  "font-size",
]);

function filterLinkStyle(style: string): string {
  return style
    .split(";")
    .map((declaration) => declaration.trim())
    .filter((declaration) => {
      const separator = declaration.indexOf(":");
      if (separator <= 0) return false;
      const property = declaration.slice(0, separator).trim().toLowerCase();
      return LINK_STYLE_PROPERTIES.has(property);
    })
    .join(";");
}

function sanitizeHtml(rawHtml: string): string {
  const fragment = parse5.parseFragment(rawHtml);
  sanitizeNode(fragment);
  return parse5.serialize(fragment);
}

// deno-lint-ignore no-explicit-any
function sanitizeNode(node: any) {
  if (!node.childNodes) return;

  // deno-lint-ignore no-explicit-any
  const kept: any[] = [];

  for (const child of node.childNodes) {
    if (child.nodeName === "#comment") {
      continue; // rimuove i commenti
    }

    if (child.nodeName === "#text") {
      kept.push(child);
      continue;
    }

    const tag: string | undefined = child.tagName;

    if (!tag || !ALLOWED_TAGS.has(tag)) {
      // Tag non ammesso: viene scartato interamente (con i suoi figli),
      // così script/style/iframe/form ecc. non possono "sopravvivere"
      // spacchettando solo il tag esterno.
      continue;
    }

    if (child.attrs) {
      const allowed = ALLOWED_ATTRS[tag] ?? new Set<string>();

      // deno-lint-ignore no-explicit-any
      child.attrs = child.attrs.filter((attr: any) => {
        const name = attr.name.toLowerCase();

        if (name.startsWith("on")) return false;
        if (!allowed.has(name)) return false;

        if (name === "href" || name === "src") {
          const value = attr.value.trim();
          const isToken = /^\{\{[A-Z][A-Z0-9_]*\}\}$/.test(value);

          if (!isToken) {
            if (/^\s*javascript:/i.test(value)) return false;
            if (value.startsWith("//")) return false; // protocol-relative
            const isHttps = /^https:\/\//i.test(value);
            const isMailto = name === "href" && /^mailto:/i.test(value);
            if (!isHttps && !isMailto) return false;
          }
        }

        if (name === "style") {
          if (/url\s*\(|expression\s*\(|javascript:/i.test(attr.value)) {
            return false;
          }
          if (tag === "a") {
            attr.value = filterLinkStyle(attr.value);
            if (!attr.value) return false;
          }
        }

        return true;
      });
    }

    sanitizeNode(child);
    kept.push(child);
  }

  node.childNodes = kept;
}

// =========================================================
// INVIO BREVO
// =========================================================

async function sendViaBrevo(
  { toEmail, toName, subject, html, tags, attachments }: {
    toEmail: string;
    toName: string;
    subject: string;
    html: string;
    tags: string[];
    attachments: AttachmentInput[];
  },
) {
  const apiKey = Deno.env.get("BREVO_API_KEY");
  const senderEmail = Deno.env.get("BREVO_SENDER_EMAIL");
  const senderName = Deno.env.get("BREVO_SENDER_NAME") ?? "Boulder Competition";

  if (!apiKey || !senderEmail) {
    throw new Error("Credenziali Brevo mancanti");
  }

  const response = await fetch("https://api.brevo.com/v3/smtp/email", {
    method: "POST",
    headers: {
      "accept": "application/json",
      "content-type": "application/json",
      "api-key": apiKey,
    },
    body: JSON.stringify({
      sender: { name: senderName, email: senderEmail },
      to: [{ email: toEmail, name: toName }],
      subject,
      htmlContent: html,
      tags,
      ...(attachments.length > 0 ? { attachment: attachments } : {}),
    }),
  });

  if (!response.ok) {
    const detail = await response.text();
    console.error("Brevo error:", detail);
    throw new Error("Invio email non riuscito");
  }

  return await response.json();
}