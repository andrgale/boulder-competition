{{flutter_js}}
{{flutter_build_config}}

// Avvio senza service worker: il service worker di Flutter salva l'app sul
// dispositivo e dopo un deploy continua a servire la versione vecchia.
// L'app usa comunque sempre la rete (Supabase), quindi non serve offline.
_flutter.loader.load();
