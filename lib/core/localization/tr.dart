import 'package:flutter/widgets.dart';

import 'app_localizations.dart';
import 'translations_lg.dart';
import 'translations_sw.dart';

/// The language the UI is currently shown in. Set by `DigiMamaApp` from the
/// mother's profile; defaults to English (e.g. in tests).
AppLanguage currentAppLanguage = AppLanguage.en;

/// Translates an English UI sentence into the current language.
///
/// The English text is the key, so code stays readable and a missing
/// translation falls back to English instead of showing nothing. Placeholders
/// like `{name}` are filled from [args]:
///
/// ```dart
/// tr('Week {week}: what to do', {'week': 12})
/// ```
String tr(String english, [Map<String, Object?> args = const {}]) =>
    translateTo(currentAppLanguage, english, args);

String translateTo(
  AppLanguage language,
  String english, [
  Map<String, Object?> args = const {},
]) {
  final table = switch (language) {
    AppLanguage.en => null,
    AppLanguage.lg => luganda,
    AppLanguage.sw => kiswahili,
  };
  var text = table?[english] ?? english;
  args.forEach((key, value) {
    text = text.replaceAll('{$key}', '$value');
  });
  return text;
}

/// Rebuilds every widget below [context] (keeping their state), so text
/// from [tr] updates right after the language changes.
void rebuildAllForLanguage(BuildContext context) {
  void rebuild(Element element) {
    element.markNeedsBuild();
    element.visitChildren(rebuild);
  }

  (context as Element).visitChildren(rebuild);
}
