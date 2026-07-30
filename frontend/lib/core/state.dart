import 'package:flutter/material.dart';

final tokenNotifier = ValueNotifier<String?>(null);
final themeModeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);

void toggleThemeMode() {
  themeModeNotifier.value = themeModeNotifier.value == ThemeMode.dark
      ? ThemeMode.light
      : ThemeMode.dark;
}
