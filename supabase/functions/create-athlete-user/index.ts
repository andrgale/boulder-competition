import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// Chiave della funzionalità in parametri_mail.pagina_function per la mail
// dell'auto-registrazione (athlete_registration_page.dart).
const REGISTRATION_MAIL_FUNCTION = 'athlete_registration_page'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
}

serve(async (req) => {
  // Preflight CORS (Flutter web): rispondere prima di leggere il body
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const body = await req.json()

    const {
      email,
      nome,
      cognome,
      issueRegistrationToken, // <-- nuovo: true solo per il flusso di auto-registrazione
    } = body

    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    )

    // ============================================
    // CHECK USER EXIST
    // ============================================

    const {
      data: usersData,
      error: usersError,
    } = await supabase.auth.admin.listUsers({ page: 1, perPage: 250 })

    if (usersError) throw usersError

    let user = usersData.users.find(
      (u) => u.email?.toLowerCase() == email.toLowerCase(),
    )

    // ============================================
    // CREATE AUTH USER
    // ============================================

    let generatedPassword: string | null = null

    if (!user) {
      generatedPassword = generateTempPassword()

      const {
        data: createdUser,
        error: createError,
      } = await supabase.auth.admin.createUser({
        email,
        password: generatedPassword,
        email_confirm: true,
        user_metadata: {
          nome,
          cognome,
        },
      })

      if (createError) throw createError

      user = createdUser.user
    }

    // ============================================
    // CHECK PROFILE
    // ============================================

    const {
      data: existingProfile,
    } = await supabase
      .from('profiles')
      .select()
      .eq('auth_user_id', user.id)
      .maybeSingle()

    let profileId = existingProfile?.id

    // ============================================
    // CREATE PROFILE
    // ============================================

    if (!existingProfile) {
      const {
        data: profile,
        error: profileError,
      } = await supabase
        .from('profiles')
        .insert({
          auth_user_id: user.id,
          email,
          nome,
          cognome,
          // NON TOGLIERE: password provvisoria monouso (cambio obbligatorio
          // al primo accesso). Gli amministratori la leggono da qui se
          // l'utente perde la mail. Si salva qui, con la service role,
          // perché chi si auto-registra non è autenticato e la RLS di
          // profiles blocca l'update fatto dall'app (errore PGRST116).
          psw_first_time: generatedPassword,
        })
        .select()
        .single()

      if (profileError) throw profileError

      profileId = profile.id

      // ============================================
      // GET ATHLETE ROLE
      // ============================================

      const {
        data: role,
        error: roleError,
      } = await supabase
        .from('roles')
        .select()
        .eq('code', 'athlete')
        .single()

      if (roleError) throw roleError

      // ============================================
      // INSERT USER ROLE
      // ============================================

      const {
        error: roleInsertError,
      } = await supabase
        .from('user_roles')
        .insert({
          profile_id: profileId,
          role_id: role.id,
        })

      if (roleInsertError) throw roleInsertError
    }

    // ============================================
    // CAMPANELLA DEL GESTIONALE: nuovo atleta dall'app
    // ============================================
    // Solo per l'auto-registrazione (issueRegistrationToken) di un utente
    // nuovo: gli utenti creati dal gestionale non generano segnalazioni.
    if (issueRegistrationToken === true && generatedPassword) {
      const { error: alertError } = await supabase
        .from('admin_notifiche')
        .insert({
          tipo: 'atleta',
          azione: 'insert',
          profile_id: profileId,
          dettagli: { email, nome, cognome },
        })
      if (alertError) console.error('admin_notifiche insert failed:', alertError)
    }

    // ============================================
    // REGISTRATION TOKEN (solo se richiesto esplicitamente)
    // ============================================

    // Un token monouso per ogni template mail configurato in parametri_mail
    // per l'auto-registrazione: send-template-email accetta il token solo
    // per il template indicato in "purpose".
    const registrationTokens: { template_code: string; token: string }[] = []

    // Mittente delle mail (parametri_team.sender_name): nel flusso di
    // auto-registrazione l'utente non è autenticato e non può leggerlo.
    let senderName: string | null = null

    if (issueRegistrationToken === true) {
      const { data: codeRows, error: codesError } = await supabase.rpc(
        'parametri_mail_codes',
        { p_pagina_function: REGISTRATION_MAIL_FUNCTION },
      )

      if (codesError) throw codesError

      const { data: parametri, error: parametriError } = await supabase
        .from('parametri_team')
        .select('sender_name')
        .eq('singleton', true)
        .maybeSingle()

      if (parametriError) throw parametriError

      senderName = parametri?.sender_name ?? null

      const templateCodes = ((codeRows ?? []) as { template_code: string | null }[])
        .map((row) => row.template_code?.trim() ?? '')
        .filter((code) => code.length > 0)

      for (const templateCode of templateCodes) {
        const { data: tokenRow, error: tokenError } = await supabase
          .from('email_send_tokens')
          .insert({
            email: email.toLowerCase(),
            purpose: templateCode,
            expires_at: new Date(Date.now() + 5 * 60 * 1000).toISOString(), // 5 minuti
          })
          .select('token')
          .single()

        if (tokenError) throw tokenError

        registrationTokens.push({ template_code: templateCode, token: tokenRow.token })
      }
    }

    return new Response(
      JSON.stringify({
        success: true,
        auth_user_id: user.id,
        profile_id: profileId,
        registration_tokens: registrationTokens,
        // compatibilità con client non aggiornati: primo token, se presente
        registration_token: registrationTokens[0]?.token ?? null,
        // NON TOGLIERE: l'app la richiede. null = l'utente esisteva già.
        temp_password: generatedPassword,
        sender_name: senderName,
      }),
      {
        headers: {
          ...corsHeaders, 'Content-Type': 'application/json',
        },
      },
    )
  } catch (err) {
    return new Response(
      JSON.stringify({
        error: err.message,
      }),
      {
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      },
    )
  }
})

function generateTempPassword(length = 12): string {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789'
  const bytes = new Uint8Array(length)
  crypto.getRandomValues(bytes)
  return Array.from(bytes, (b) => chars[b % chars.length]).join('')
}