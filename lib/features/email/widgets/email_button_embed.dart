import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

import '../utils/email_button_html.dart';
import 'email_button_dialog.dart';

/// Bottone della mail come elemento dell'editor
/// (Delta: `{"email_button": "<json>"}`).
class EmailButtonBlockEmbed extends CustomBlockEmbed {
  EmailButtonBlockEmbed(EmailButtonData data)
    : super(EmailButtonHtml.embedType, data.toJsonString());
}

/// Disegna il bottone nell'editor; al clic apre la finestra per modificarlo
/// o eliminarlo.
class EmailButtonEmbedBuilder extends EmbedBuilder {
  const EmailButtonEmbedBuilder();

  @override
  String get key => EmailButtonHtml.embedType;

  @override
  bool get expanded => false;

  @override
  Widget build(BuildContext context, EmbedContext embedContext) {
    final raw = embedContext.node.value.data;
    EmailButtonData data;
    try {
      data = EmailButtonData.fromJsonString(raw as String);
    } catch (_) {
      return const SizedBox.shrink();
    }
    final color = Color(
      int.parse('FF${data.color.substring(1)}', radix: 16),
    );

    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: MouseRegion(
          cursor: embedContext.readOnly
              ? MouseCursor.defer
              : SystemMouseCursors.click,
          child: GestureDetector(
            onTap: embedContext.readOnly
                ? null
                : () => _edit(context, embedContext, data),
            child: Tooltip(
              message: data.url,
              child: EmailButtonPreview(text: data.text, color: color),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    EmbedContext embedContext,
    EmailButtonData data,
  ) async {
    final controller = embedContext.controller;
    final offset = embedContext.node.documentOffset;
    final result = await showEmailButtonDialog(context, current: data);
    if (result == null) return;
    if (result.delete) {
      controller.replaceText(
        offset,
        1,
        '',
        TextSelection.collapsed(offset: offset),
      );
      return;
    }
    controller.replaceText(
      offset,
      1,
      EmailButtonBlockEmbed(result.data!),
      TextSelection.collapsed(offset: offset + 1),
    );
  }
}
