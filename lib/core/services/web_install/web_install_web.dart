import 'dart:js_interop';

import 'web_install_service.dart';

/// Oggetto window.boulderInstall definito in web/index.html.
@JS('boulderInstall')
external _BoulderInstallJs? get _boulderInstall;

extension type _BoulderInstallJs._(JSObject _) implements JSObject {
  external bool isStandalone();
  external bool isIos();
  external bool isMobile();
  external bool canPrompt();
  external JSPromise<JSString> prompt();
}

class _BrowserWebInstallApi implements WebInstallApi {
  _BrowserWebInstallApi(this._js);

  final _BoulderInstallJs _js;

  @override
  bool get isStandalone => _js.isStandalone();

  @override
  bool get isIos => _js.isIos();

  @override
  bool get isMobile => _js.isMobile();

  @override
  bool get canPrompt => _js.canPrompt();

  @override
  Future<String> prompt() async {
    try {
      return (await _js.prompt().toDart).toDart;
    } catch (_) {
      return 'unavailable';
    }
  }
}

/// null se lo script non c'è (es. index.html non aggiornato).
WebInstallApi? webInstallApi() {
  try {
    final js = _boulderInstall;
    return js == null ? null : _BrowserWebInstallApi(js);
  } catch (_) {
    return null;
  }
}
