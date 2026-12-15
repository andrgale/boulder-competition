import 'dart:js_interop';

@JS('location')
external _Location get _location;

extension type _Location._(JSObject _) implements JSObject {
  external void reload();
}

/// Ricarica la pagina: index.html e main.dart.js sono serviti con
/// Cache-Control: no-cache (web/_headers), quindi arriva l'ultima versione.
void reloadApp() => _location.reload();
