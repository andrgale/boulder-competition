// Service worker per le notifiche push della versione web (app atleti).
//
// Ogni push viene SEMPRE mostrata come notifica di sistema, anche con la
// pagina aperta. iOS/Safari (app installata nella Home) considera "silent
// push" ogni push che non mostra subito una notifica e dopo 3 revoca la
// sottoscrizione senza avvisare: FCM continua a rispondere 200 ma al
// telefono non arriva più nulla. L'SDK Firebase, con la pagina in primo
// piano, non mostra la notifica e la passa a FirebaseMessaging.onMessage:
// per questo il push è gestito qui e quello di Firebase viene saltato.
// Effetto: con l'app aperta compare la notifica di sistema, non il banner
// interno (ForegroundPushBanner).
//
// I valori devono coincidere con lib/core/services/firebase_web_config.dart.

// Registrato prima di Firebase: stopImmediatePropagation impedisce al
// gestore dell'SDK di ricevere lo stesso push (niente notifiche doppie).
self.addEventListener('push', (event) => {
  event.stopImmediatePropagation();

  let payload = {};
  try {
    payload = event.data ? event.data.json() : {};
  } catch (_) {
    payload = { notification: { body: event.data ? event.data.text() : '' } };
  }
  // Formato FCM: { notification: {title, body, icon}, data: {...}, fcmMessageId }
  const notification = payload.notification || {};
  const data = payload.data || {};
  const title = notification.title || data.title || 'Notifica';

  event.waitUntil(
    self.registration.showNotification(title, {
      body: notification.body || data.body || '',
      icon: notification.icon || '/icons/Icon-192.png',
      badge: '/icons/Icon-192.png',
      tag: payload.fcmMessageId || undefined,
      data,
    }),
  );
});

// Click sulla notifica: porta in primo piano l'app se è già aperta,
// altrimenti la apre sulla home dell'atleta. Registrato prima di Firebase
// per avere la precedenza.
self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const route = '/#/athlete-home';
  const target = new URL(route || '/', self.location.origin).href;
  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then((list) => {
      for (const client of list) {
        if (client.url.startsWith(self.location.origin) && 'focus' in client) {
          return client.focus().then((focused) => {
            // cambia solo la parte dopo '#': l'app non si ricarica
            // navigate funziona solo sulle pagine controllate dal service
            // worker: se fallisce l'app resta aperta dov'era
            if (route && 'navigate' in focused) {
              return focused.navigate(target).catch(() => focused);
            }
            return focused;
          });
        }
      }
      return clients.openWindow(target);
    }),
  );
});

importScripts('https://www.gstatic.com/firebasejs/10.14.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.14.1/firebase-messaging-compat.js');

// Valori dell'app Web del progetto Firebase "bouldercompetition" (console
// Firebase > Impostazioni progetto > Le tue app > app Web): gli stessi di
// lib/core/services/firebase_web_config.dart. Finché restano DA_COMPILARE
// l'app non registra il service worker per le push web.
firebase.initializeApp({
  apiKey: 'AIzaSyC54Sk1A8Xy__JYBfwhG3UQZULJs_fUBKA',
  appId: '1:628026000616:web:5d0b6333b835e83229f55d',
  messagingSenderId: '628026000616',
  projectId: 'bouldercompetition',
  authDomain: 'bouldercompetition.firebaseapp.com',
  storageBucket: 'bouldercompetition.firebasestorage.app',
});

// L'SDK resta necessario per la registrazione del token (getToken) dall'app;
// i push li mostra il gestore registrato sopra.
firebase.messaging();
