import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Rotta della home dell'app smartphone (area soci).
const kMemberHomeRoute = '/athlete-home';

/// Freccia "indietro" standard per l'AppBar delle pagine dell'area soci.
///
/// Torna alla pagina precedente (pop). Se non c'è una pagina precedente
/// nello stack (es. pagina aperta da deep link o notifica), porta alla home,
/// così la freccia funziona sempre.
///
/// Usare come `AppBar(leading: const MemberBackButton())`.
class MemberBackButton extends StatelessWidget {
  const MemberBackButton({super.key, this.enabled = true});

  /// Se false la freccia è disabilitata (es. durante un salvataggio).
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return BackButton(
      onPressed: enabled ? () => memberGoBack(context) : null,
    );
  }
}

/// Torna alla pagina precedente; se non esiste, va alla home soci.
void memberGoBack<T extends Object?>(BuildContext context, [T? result]) {
  if (context.canPop()) {
    context.pop(result);
  } else {
    context.go(kMemberHomeRoute);
  }
}
