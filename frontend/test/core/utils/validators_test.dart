import 'package:crewsync/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.required', () {
    test('rejects null and blank values', () {
      expect(Validators.required(null), isNotNull);
      expect(Validators.required('   '), isNotNull);
    });

    test('accepts a non-empty value', () {
      expect(Validators.required('Budi'), isNull);
    });
  });

  group('Validators.email', () {
    test('rejects empty and malformed emails', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('budi'), isNotNull);
      expect(Validators.email('budi@'), isNotNull);
      expect(Validators.email('budi@crewsync'), isNotNull);
    });

    test('accepts a valid email', () {
      expect(Validators.email('owner@crewsync.test'), isNull);
    });
  });

  group('Validators.password', () {
    test('rejects short passwords', () {
      expect(Validators.password('1234567'), isNotNull);
    });

    test('accepts passwords with at least 8 characters', () {
      expect(Validators.password('password'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('rejects an empty confirmation', () {
      expect(Validators.confirmPassword('', 'password'), isNotNull);
    });

    test('rejects a mismatch', () {
      expect(Validators.confirmPassword('password1', 'password'), isNotNull);
    });

    test('accepts identical values', () {
      expect(Validators.confirmPassword('password', 'password'), isNull);
    });
  });

  group('Validators.phone', () {
    test('allows an empty optional phone', () {
      expect(Validators.phone(''), isNull);
      expect(Validators.phone(null), isNull);
    });

    test('rejects non-numeric phone numbers', () {
      expect(Validators.phone('abcdefgh'), isNotNull);
    });

    test('accepts a formatted Indonesian number', () {
      expect(Validators.phone('+62 812-0000-0001'), isNull);
    });
  });
}
