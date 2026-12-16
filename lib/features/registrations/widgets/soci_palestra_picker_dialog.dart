import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:boulder_competition/l10n/app_localizations.dart';

import '../data/soci_palestra_service.dart';

/// Ricerca e scelta di un socio della palestra (gym_administrator).
/// Restituisce il socio scelto, o null se l'utente chiude.
Future<SocioPalestra?> showSociPalestraPicker(
  BuildContext context, {
  SociPalestraService? service,
}) {
  return showDialog<SocioPalestra>(
    context: context,
    builder: (_) => _SociPalestraPickerDialog(
      service: service ?? SociPalestraService(),
    ),
  );
}

class _SociPalestraPickerDialog extends StatefulWidget {
  const _SociPalestraPickerDialog({required this.service});

  final SociPalestraService service;

  @override
  State<_SociPalestraPickerDialog> createState() =>
      _SociPalestraPickerDialogState();
}

class _SociPalestraPickerDialogState extends State<_SociPalestraPickerDialog> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<SocioPalestra> _soci = const [];
  bool _loading = false;
  String? _errore;
  String _ultimaRicerca = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(value));
  }

  Future<void> _search(String value) async {
    final query = value.trim();
    if (query == _ultimaRicerca) return;
    _ultimaRicerca = query;
    if (query.length < 2) {
      setState(() {
        _soci = const [];
        _errore = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _errore = null;
    });
    final l10n = AppLocalizations.of(context)!;
    try {
      final soci = await widget.service.search(query);
      if (!mounted || query != _ultimaRicerca) return;
      setState(() {
        _soci = soci;
        _loading = false;
      });
    } on SociPalestraException catch (error) {
      if (!mounted || query != _ultimaRicerca) return;
      setState(() {
        _soci = const [];
        _loading = false;
        _errore = switch (error.errore) {
          SociPalestraErrore.nonConfigurata => l10n.registrationGymNotConfigured,
          SociPalestraErrore.nonAutorizzato => l10n.registrationGymForbidden,
          SociPalestraErrore.palestra => l10n.registrationGymError,
          SociPalestraErrore.rete => l10n.registrationGymNetwork,
        };
      });
    }
  }

  String _subtitle(SocioPalestra s, AppLocalizations l10n) {
    final parts = <String>[
      if (s.nrSocio != null) l10n.registrationGymMemberNr(s.nrSocio.toString()),
      if (s.dataNascita != null) DateFormat('dd/MM/yyyy').format(s.dataNascita!),
      if (s.sesso != null) s.sesso!,
      s.email ?? l10n.registrationGymNoEmail,
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final query = _controller.text.trim();

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_errore != null) {
      body = Center(
        child: Text(_errore!, textAlign: TextAlign.center),
      );
    } else if (query.length < 2) {
      body = Center(child: Text(l10n.registrationGymMinChars));
    } else if (_soci.isEmpty) {
      body = Center(child: Text(l10n.registrationGymNoResults));
    } else {
      body = ListView.separated(
        itemCount: _soci.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final s = _soci[index];
          return ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text('${s.cognome} ${s.nome}'.trim()),
            subtitle: Text(_subtitle(s, l10n)),
            trailing: s.email == null
                ? Tooltip(
                    message: l10n.registrationGymNoEmail,
                    child: const Icon(Icons.warning_amber_outlined),
                  )
                : null,
            onTap: () => Navigator.of(context).pop(s),
          );
        },
      );
    }

    return AlertDialog(
      title: Text(l10n.registrationGymPick),
      content: SizedBox(
        width: 520,
        height: 420,
        child: Column(
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.registrationGymSearchHint,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() {});
                _onChanged(value);
              },
              onSubmitted: _search,
            ),
            const SizedBox(height: 12),
            Expanded(child: body),
            const SizedBox(height: 8),
            Text(
              l10n.registrationGymPrivacyNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
      ],
    );
  }
}
