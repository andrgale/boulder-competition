/// Riga del catalogo `email_variabili`: una variabile utilizzabile nei
/// template mail, con tipo, etichetta e origine del valore.
class EmailVariableCatalogModel {
  final String codice;
  final String etichetta;
  final String? descrizione;
  final String dataType;

  /// Id di contesto accettati (socio, profilo, tesseramento, ordine).
  final List<String> contesti;

  /// Il valore lo passa la funzionalità che invia la mail (es. PASSWORD).
  final bool fornitaDalChiamante;
  final bool sensibile;
  final String? sorgenteTabella;
  final String? sorgenteCampo;
  final String resolver;

  /// Variabile equivalente: non va proposta nei template nuovi.
  final String? aliasDi;
  final int ordine;
  final bool attivo;

  const EmailVariableCatalogModel({
    required this.codice,
    required this.etichetta,
    this.descrizione,
    required this.dataType,
    this.contesti = const [],
    this.fornitaDalChiamante = false,
    this.sensibile = false,
    this.sorgenteTabella,
    this.sorgenteCampo,
    required this.resolver,
    this.aliasDi,
    this.ordine = 0,
    this.attivo = true,
  });

  /// Proponibile nel popup "Nuova variabile".
  bool get selectable => attivo && aliasDi == null;

  factory EmailVariableCatalogModel.fromMap(Map<String, dynamic> map) =>
      EmailVariableCatalogModel(
        codice: map['codice'] as String,
        etichetta: map['etichetta'] as String,
        descrizione: map['descrizione'] as String?,
        dataType: map['data_type'] as String? ?? 'text',
        contesti: ((map['contesti'] as List?) ?? const [])
            .map((value) => value as String)
            .toList(),
        fornitaDalChiamante: map['fornita_dal_chiamante'] as bool? ?? false,
        sensibile: map['sensibile'] as bool? ?? false,
        sorgenteTabella: map['sorgente_tabella'] as String?,
        sorgenteCampo: map['sorgente_campo'] as String?,
        resolver: map['resolver'] as String,
        aliasDi: map['alias_di'] as String?,
        ordine: (map['ordine'] as num?)?.toInt() ?? 0,
        attivo: map['attivo'] as bool? ?? true,
      );
}
