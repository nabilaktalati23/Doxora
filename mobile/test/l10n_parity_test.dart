import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _locales = ['en', 'tr', 'ar'];

File _arbFile(String locale) => File('lib/l10n/app_$locale.arb');

Map<String, dynamic> _readArb(String locale) =>
    jsonDecode(_arbFile(locale).readAsStringSync()) as Map<String, dynamic>;

/// Message keys only: resource attributes (`@key`) and `@@locale` are skipped.
Set<String> _messageKeys(Map<String, dynamic> arb) =>
    arb.keys.where((key) => !key.startsWith('@')).toSet();

void main() {
  final arbs = {for (final locale in _locales) locale: _readArb(locale)};

  test('each ARB file declares its own locale', () {
    for (final locale in _locales) {
      expect(arbs[locale]!['@@locale'], locale);
    }
  });

  test('ARB key parity is 100% across English, Turkish and Arabic', () {
    final english = _messageKeys(arbs['en']!);
    expect(english, isNotEmpty);
    for (final locale in ['tr', 'ar']) {
      final keys = _messageKeys(arbs[locale]!);
      expect(
        keys.difference(english),
        isEmpty,
        reason: '$locale has extra keys',
      );
      expect(english.difference(keys), isEmpty, reason: '$locale lacks keys');
    }
  });

  test('every message is a non-empty string in every language', () {
    for (final locale in _locales) {
      for (final key in _messageKeys(arbs[locale]!)) {
        final value = arbs[locale]![key];
        expect(value, isA<String>(), reason: '$locale/$key');
        expect((value as String).trim(), isNotEmpty, reason: '$locale/$key');
      }
    }
  });

  test('no ARB file contains the brand name', () {
    for (final locale in _locales) {
      final text = _arbFile(locale).readAsStringSync().toLowerCase();
      expect(text.contains('doxora'), isFalse, reason: 'app_$locale.arb');
    }
  });

  test('Turkish and Arabic are not copies of the English text', () {
    // Names that are the same in every language: file formats and units.
    const universal = {
      'filesCategoryPdf',
      'filesCategoryWord',
      'fileSizeBytes',
      'fileSizeKilobytes',
      'fileSizeMegabytes',
      'fileSizeGigabytes',
      // Paper sizes keep their names in every language.
      'exportPaperA4',
      'exportPaperLetter',
    };
    for (final locale in ['tr', 'ar']) {
      for (final key in _messageKeys(arbs['en']!)) {
        if (universal.contains(key)) continue;
        expect(
          arbs[locale]![key],
          isNot(arbs['en']![key]),
          reason: '$locale/$key',
        );
      }
    }
  });

  test('Arabic messages contain no Latin letters', () {
    final latin = RegExp('[A-Za-z]');
    // What Arabic writes in Latin letters on purpose: the file format "PDF", as
    // the approved design does, the shop of a sample document's name, and the
    // words of the plural syntax and the names of the placeholders (`date`,
    // `time`), which are code and not text.
    final allowed = RegExp(
      'PDF|pdf|HTTPS|A4|Letter|Atlas Market|Word|Office|KB|MB|GB|count|date|time|number|position|plural|few|many|other|'
      'max|current|total|value|name|size|app|title|files|pages|needed|available|done|text|first|second|source|'
      '(?<![A-Za-z])B(?![A-Za-z])',
    );
    for (final key in _messageKeys(arbs['ar']!)) {
      final text = (arbs['ar']![key] as String).replaceAll(allowed, '');
      expect(latin.hasMatch(text), isFalse, reason: key);
    }
  });
}
