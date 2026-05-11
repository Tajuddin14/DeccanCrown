import 'package:flutter/material.dart';

/// Theme is locked to light mode. Dark mode has been disabled.
class ThemeController {
  ThemeController._();

  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.light);

  static bool get isDark => false;

  /// Always resolves to light — retained for API compatibility.
  static Future<void> initialize() async {}

  /// No-op — dark mode is disabled.
  static Future<void> toggle() async {}
}
