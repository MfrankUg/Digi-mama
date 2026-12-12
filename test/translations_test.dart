import 'dart:io';

import 'package:digimama_app/core/localization/app_localizations.dart';
import 'package:digimama_app/core/localization/translations_lg.dart';
import 'package:digimama_app/core/localization/translations_sw.dart';
import 'package:digimama_app/core/localization/tr.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every English literal passed to tr('...') in lib/.
Set<String> _trKeysInSource() {
  final keys = <String>{};
  final literal = RegExp(r"\btr\(\s*'((?:[^'\\\n]|\\.)*)'");
  for (final entity in Directory('lib').listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    if (entity.path.contains('translations_')) continue;
    // Join adjacent string literals split across lines.
    final source = entity
        .readAsStringSync()
        .replaceAll(RegExp(r"'\s*\n\s*'"), '');
    for (final m in literal.allMatches(source)) {
      keys.add(
        m.group(1)!.replaceAll(r"\'", "'").replaceAll(r'\n', '\n'),
      );
    }
  }
  return keys;
}

Set<String> _placeholders(String s) =>
    RegExp(r'\{\w+\}').allMatches(s).map((m) => m.group(0)!).toSet();

void main() {
  final keys = _trKeysInSource();

  test('finds the app strings', () {
    expect(keys.length, greaterThan(600));
  });

  for (final (name, table) in [('Luganda', luganda), ('Kiswahili', kiswahili)]) {
    test('every tr() string has a $name translation', () {
      final missing = keys.where((k) => !table.containsKey(k)).toList();
      expect(missing, isEmpty, reason: 'Missing $name: ${missing.take(10)}');
    });

    test('$name keeps every {placeholder}', () {
      final broken = table.entries
          .where((e) => !_placeholders(e.key).containsAll(_placeholders(e.value)) ||
              !_placeholders(e.value).containsAll(_placeholders(e.key)))
          .map((e) => e.key)
          .toList();
      expect(broken, isEmpty);
    });
  }

  test('translateTo fills placeholders and falls back to English', () {
    expect(
      translateTo(AppLanguage.lg, 'Week {week}: what to do', {'week': 20}),
      'Wiiki 20: eby\'okukola',
    );
    expect(
      translateTo(AppLanguage.sw, 'Week {week}: what to do', {'week': 20}),
      'Wiki 20: cha kufanya',
    );
    expect(translateTo(AppLanguage.lg, 'Not a known string'), 'Not a known string');
    expect(translateTo(AppLanguage.en, 'Book'), 'Book');
  });
}
