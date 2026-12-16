# Integrazione soci della palestra (gym_administrator)

Nella **Nuova iscrizione** l'organizzatore sceglie un socio attivo della palestra e ne riporta i dati
(cognome, nome, email, sesso, data di nascita). Specifica dell'API lato palestra:
`gym_administrator/docs/API_SOCI.md`.

```
App boulder ──JWT──▶ Edge Function soci-palestra (boulder) ──id + segreto──▶ Edge Function cerca-soci (palestra)
                    controlla soci.palestra.read                              soci attivi, max 25, log ricerche
```

## Attivazione

1. **Palestra** (progetto gym_administrator)
   - `supabase db push --remote` (migration `20261216100000_gym_integrazione_soci.sql`)
   - `supabase functions deploy cerca-soci`
   - App amministratori → Configurazione → Dispositivi → Aggiungi: nome "Boulder Competition",
     tipo **Integrazione esterna**. Con il pulsante della chiave copia indirizzo, `dispositivo_id`
     e segreto.
2. **Boulder** (questo progetto)
   - `supabase db push --remote` (migration `20261216100000_soci_palestra.sql`: colonna
     `registrations.socio_palestra_id`, permesso `soci.palestra.read` al ruolo admin)
   - secret della funzione:
     ```
     supabase secrets set --project-ref <ref-boulder> \
       GYM_SOCI_URL=https://<ref-palestra>.supabase.co/functions/v1/cerca-soci \
       GYM_SOCI_DISPOSITIVO_ID=<dispositivo_id> \
       GYM_SOCI_SEGRETO=<segreto>
     ```
   - `supabase functions deploy soci-palestra`
   - Per dare la ricerca ad altri ruoli: Amministrazione → Ruoli → Gestione ruolo → permesso
     `soci.palestra.read`.

Senza secret, o senza permesso, il pulsante non compare: l'app funziona come prima.

## Sicurezza e privacy

- Id e segreto stanno solo nei secret di boulder; l'app non li vede mai.
- Revoca immediata: in palestra disattiva il dispositivo o rigenera il segreto.
- La palestra restituisce solo i dati per l'iscrizione e registra ogni ricerca (`integrazioni_log`,
  con l'email dell'organizzatore).
- Se palestra e organizzatore della gara sono soggetti diversi, la comunicazione dei dati dei soci
  va indicata nelle informative privacy di entrambi.
