import 'package:flutter/foundation.dart';

/// true quando il cliente attivato è un ambiente di test
/// (campo clienti.fl_test del database centrale, salvato in locale
/// all'attivazione e riletto a ogni avvio).
final ValueNotifier<bool> testEnvironmentNotifier = ValueNotifier<bool>(false);
