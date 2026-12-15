import 'package:flutter/material.dart';

/// Testo con il nome dell'applicazione (titoli di login, barra in alto).
///
/// In cycling_administration colora la "y" di "Cycling"; in Boulder
/// Competition non c'è un marchio grafico, quindi è un Text normale. La
/// classe resta per avere lo stesso punto in cui personalizzarlo.
class BrandText extends StatelessWidget {
  const BrandText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: style,
    textAlign: textAlign,
    overflow: overflow,
    maxLines: maxLines,
  );
}
