// The search by name (lib/features/documents/presentation/document_search.dart):
// what counts as the same word.
import 'package:document_app/features/documents/presentation/document_search.dart';
import 'package:flutter_test/flutter_test.dart';

bool finds(String name, String query) =>
    matchesAllTerms(normalizeForSearch(name), searchTerms(query));

void main() {
  group('English', () {
    test('ignores case and extra spaces', () {
      expect(finds('Rental Agreement', 'rental'), isTrue);
      expect(finds('Rental Agreement', '  AGREE  '), isTrue);
      expect(finds('Rental Agreement', 'rental   agreement'), isTrue);
    });

    test('every word must be there, in any order', () {
      expect(finds('Atlas Market invoice', 'invoice atlas'), isTrue);
      expect(finds('Atlas Market invoice', 'atlas receipt'), isFalse);
    });

    test('an empty query has no words and matches everything', () {
      expect(searchTerms(''), isEmpty);
      expect(searchTerms('   '), isEmpty);
      expect(matchesAllTerms('anything', const []), isTrue);
    });

    test('drops accents', () {
      expect(finds('Café menu', 'cafe'), isTrue);
      expect(finds('Cafe menu', 'café'), isTrue);
    });
  });

  group('Turkish', () {
    test('the four letters i are one', () {
      expect(finds('KİRA sözleşmesi', 'kira'), isTrue);
      expect(finds('kira', 'KİRA'), isTrue);
      expect(finds('ışık raporu', 'ISIK'), isTrue);
      expect(finds('ISIK', 'ışık'), isTrue);
      expect(finds('İstanbul', 'istanbul'), isTrue);
    });

    test('is found without the special letters', () {
      expect(finds('Kira sözleşmesi', 'sozlesme'), isTrue);
      expect(finds('Oturma izni', 'IZNI'), isTrue);
      expect(finds('Çalışma ağacı', 'calisma agaci'), isTrue);
      expect(finds('sozlesme', 'sözleşme'), isTrue);
    });
  });

  group('Arabic', () {
    test('ignores the marks of vowels and the stretching letter', () {
      expect(finds('عَقْدُ الإيجار', 'عقد'), isTrue);
      expect(finds('مــستند', 'مستند'), isTrue);
    });

    test('the forms of alef are one letter, and ى is ي', () {
      expect(finds('عقد الإيجار', 'الايجار'), isTrue);
      expect(finds('أحمد', 'احمد'), isTrue);
      expect(finds('آمنة', 'امنة'), isTrue);
      expect(finds('مستشفى', 'مستشفي'), isTrue);
    });

    test('Arabic and Latin words in one name', () {
      expect(finds('فاتورة Atlas Market', 'atlas فاتورة'), isTrue);
    });
  });

  test('a word that is not in the name is not found', () {
    expect(finds('Rental agreement', 'invoice'), isFalse);
    expect(finds('Kira sözleşmesi', 'fatura'), isFalse);
    expect(finds('عقد الإيجار', 'فاتورة'), isFalse);
  });
}
