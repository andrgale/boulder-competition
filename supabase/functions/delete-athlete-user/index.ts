import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
}

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  })
}

serve(async (req) => {
  // Preflight CORS (Flutter web): rispondere prima di leggere il body
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {

    const body = await req.json()
    console.log("BODY:", body)

    const { profileId } = body
    // true = cancella anche tutti i dati dell'atleta e i suoi file
    const deleteAllData = body.deleteAllData === true

    if (!profileId) {
      throw new Error("profileId mancante")
    }

    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    )

    // =====================================
    // CHI CHIAMA: controllo dei permessi
    // =====================================
    // La funzione usa la chiave di servizio: senza questo controllo
    // chiunque con la chiave pubblica potrebbe cancellare un utente.
    const jwt = (req.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '')
    const { data: caller, error: callerError } = await supabase.auth.getUser(jwt)
    if (callerError || !caller?.user) {
      return jsonResponse({ error: 'Utente non autenticato' }, 401)
    }
    const { data: callerProfile } = await supabase
      .from('profiles')
      .select('id')
      .eq('auth_user_id', caller.user.id)
      .maybeSingle()
    if (!callerProfile) {
      return jsonResponse({ error: 'Profilo non trovato' }, 403)
    }
    // stessa funzione dei permessi dell'app, eseguita come chi chiama
    const callerClient = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      { global: { headers: { Authorization: `Bearer ${jwt}` } } },
    )
    const hasPermission = async (code: string) => {
      const { data, error } = await callerClient.rpc(
        'has_permission',
        { permission_code: code },
      )
      if (error) throw error
      return data === true
    }
    // Cancellazione utenza e di tutti i dati: Sicurezza › Utenti
    // (security.admin).
    const isSecurityAdmin = await hasPermission('security.admin')
    const allowed = isSecurityAdmin
    if (!allowed) {
      return jsonResponse({ error: 'Permesso negato' }, 403)
    }
    const actorId: string = callerProfile.id
    if (actorId === profileId) {
      return jsonResponse({ error: 'Non puoi cancellare il tuo utente' }, 400)
    }

    // =====================================
    // GET PROFILE
    // =====================================

    const { data: profile, error: profileError } =
      await supabase
        .from('profiles')
        .select()
        .eq('id', profileId)
        .single()

    if (profileError) throw profileError

    const authUserId = profile.auth_user_id

    if (!authUserId) {
      throw new Error("auth_user_id mancante")
    }

    console.log("Deleting user:", authUserId)

    // =====================================
    // CHECK: impedisci cancellazione ultimo admin
    // =====================================

    const { data: adminRole, error: adminRoleError } = await supabase
      .from('roles')
      .select('id')
      .eq('code', 'admin')
      .single()

    if (adminRoleError) throw adminRoleError

    const { data: profileRoles, error: profileRolesError } = await supabase
      .from('user_roles')
      .select('role_id')
      .eq('profile_id', profileId)

    if (profileRolesError) throw profileRolesError

    const isAdmin = profileRoles?.some(r => r.role_id === adminRole.id)

    if (isAdmin) {
      const { count, error: countError } = await supabase
        .from('user_roles')
        .select('*', { count: 'exact', head: true })
        .eq('role_id', adminRole.id)

      if (countError) throw countError

      if ((count ?? 0) <= 1) {
        return new Response(
          JSON.stringify({
            error: "Impossibile eliminare l'utente: è l'unico amministratore presente nel sistema.",
          }),
          { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
        )
      }
    }

    // =====================================
    // CANCELLAZIONE DI TUTTI I DATI (opzione)
    // =====================================
    // Prima di toccare utente e profilo: se la funzione SQL si ferma (es.
    // l'utente è autore di gare, template o import) non è cambiato nulla.
    let deletedFiles = 0
    const fileErrors: string[] = []
    let deletedRegistrations = 0

    if (deleteAllData) {
      const { data: result, error: dataError } = await supabase.rpc(
        'cancella_dati_utente',
        { p_profile_id: profileId, p_actor_id: actorId },
      )
      if (dataError) throw dataError

      deletedRegistrations = result?.iscrizioni ?? 0
      const files = (result?.files ?? []) as { bucket: string; path: string }[]
      const byBucket = new Map<string, string[]>()
      for (const f of files) {
        if (!f?.bucket || !f?.path) continue
        byBucket.set(f.bucket, [...(byBucket.get(f.bucket) ?? []), f.path])
      }
      for (const [bucket, paths] of byBucket) {
        const { data: removed, error: removeError } =
          await supabase.storage.from(bucket).remove(paths)
        if (removeError) {
          fileErrors.push(`${bucket}: ${removeError.message}`)
        } else {
          deletedFiles += removed?.length ?? 0
        }
      }
    }

    // =====================================
    // CHECK: record che bloccano la cancellazione del profilo
    // =====================================
    // profiles.auth_user_id ha ON DELETE CASCADE: cancellando l'utenza si
    // cancella anche il profilo. Se il profilo è ancora autore di record con
    // FK RESTRICT, deleteUser fallirebbe con un generico "Database error
    // deleting user": si controlla prima e si spiega cosa blocca.
    // Con deleteAllData il controllo arriva dopo cancella_dati_utente, che ha
    // già tolto le iscrizioni dell'atleta (e bloccato i record della società).
    const { data: blocking, error: blockingError } = await supabase.rpc(
      'riferimenti_bloccanti_profilo',
      { p_profile_id: profileId },
    )
    if (blockingError) throw blockingError
    if (blocking) {
      return jsonResponse({
        error:
          `Impossibile eliminare l'utente: risulta ancora autore di ${blocking}. ` +
          'Riassegna o elimina prima questi record.',
      }, 409)
    }

    console.log("Deleting user:", authUserId)

    // =====================================
    // DELETE AUTH USER — FATTO PRIMA
    // =====================================
    // Cancella a cascata anche il profilo (FK auth_user_id ON DELETE
    // CASCADE) e quindi i ruoli: le cancellazioni qui sotto restano come
    // sicurezza. Se fallisce, utenza, profilo e ruoli restano intatti:
    // stato consistente, si può ritentare in sicurezza.

    const { error: authDeleteError } =
      await supabase.auth.admin.deleteUser(authUserId)

    if (authDeleteError) throw authDeleteError

    // =====================================
    // DELETE USER ROLES
    // =====================================

    const { error: rolesDeleteError } = await supabase
      .from('user_roles')
      .delete()
      .eq('profile_id', profileId)

    if (rolesDeleteError) throw rolesDeleteError

    // =====================================
    // DELETE PROFILE
    // =====================================

    const { error: profileDeleteError } = await supabase
      .from('profiles')
      .delete()
      .eq('id', profileId)

    if (profileDeleteError) throw profileDeleteError

    // log: via le righe di profilo e ruoli, autore anonimo
    if (deleteAllData) {
      const { error: logError } = await supabase.rpc(
        'pulisci_log_profilo',
        { p_profile_id: profileId },
      )
      if (logError) console.error('pulisci_log_profilo:', logError.message)
    }

    console.log("DELETE COMPLETED")

    return jsonResponse({
      success: true,
      deleteAllData,
      deletedRegistrations,
      deletedFiles,
      fileErrors,
    })

  } catch (err) {
    console.error("DELETE ERROR:", err)

    return new Response(
      JSON.stringify({
        error: err.message,
      }),
      { status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      },
    )
  }
})
