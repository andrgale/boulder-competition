import 'package:flutter/material.dart';

import '../../core/services/test_environment.dart';
import '../../l10n/app_localizations.dart';

/// Banner rosso lampeggiante "Ambiente di test", visibile solo se il cliente
/// attivato ha fl_test = true. [compact]: solo "TEST" (schermi stretti).
class TestEnvironmentBadge extends StatelessWidget {
  const TestEnvironmentBadge({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: testEnvironmentNotifier,
      builder: (context, isTest, _) =>
          isTest ? _BlinkingBadge(compact: compact) : const SizedBox.shrink(),
    );
  }
}

class _BlinkingBadge extends StatefulWidget {
  const _BlinkingBadge({required this.compact});

  final bool compact;

  @override
  State<_BlinkingBadge> createState() => _BlinkingBadgeState();
}

class _BlinkingBadgeState extends State<_BlinkingBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat(reverse: true);

  late final Animation<double> _opacity = Tween<double>(
    begin: 0.35,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context)!.testEnvironmentMessage1;
    return Tooltip(
      message: label,
      child: FadeTransition(
        opacity: _opacity,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 8 : 14,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: Colors.red.shade700,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withValues(alpha: 0.45),
                blurRadius: 10,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(
                widget.compact ? 'TEST' : label.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Striscia rossa a tutta larghezza in cima allo schermo (app soci, che non
/// ha una barra comune a tutte le pagine). Se il cliente non è di test
/// restituisce [child] invariato.
class TestEnvironmentStrip extends StatelessWidget {
  const TestEnvironmentStrip({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: testEnvironmentNotifier,
      child: child,
      builder: (context, isTest, child) {
        if (!isTest) return child!;
        return Column(
          children: [
            Material(
              color: Colors.red.shade700,
              child: SafeArea(
                bottom: false,
                child: SizedBox(
                  width: double.infinity,
                  height: 30,
                  child: Center(child: _BlinkingLabel()),
                ),
              ),
            ),
            // la striscia occupa già la status bar: le pagine sotto non
            // devono aggiungere di nuovo il margine superiore
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: child!,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BlinkingLabel extends StatefulWidget {
  @override
  State<_BlinkingLabel> createState() => _BlinkingLabelState();
}

class _BlinkingLabelState extends State<_BlinkingLabel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context)!.testEnvironmentMessage1;
    return FadeTransition(
      opacity: Tween<double>(begin: 0.3, end: 1).animate(_controller),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Colors.white,
            size: 18,
          ),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}
