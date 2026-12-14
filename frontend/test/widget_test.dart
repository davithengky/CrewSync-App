import 'package:flutter_test/flutter_test.dart';
import 'package:crewsync/core/utils/query.dart';
import 'package:crewsync/core/utils/validators.dart';

void main() {
  test('Q memiliki value-equality', () {
    expect(const Q({'a': '1'}) == const Q({'a': '1'}), true);
    expect(const Q({'a': '1'}).set('a', null).m.isEmpty, true);
  });

  test('validator email & password', () {
    expect(V.email('a@b.co'), null);
    expect(V.email('salah'), isNotNull);
    expect(V.password('1234567'), isNotNull);
    expect(V.password('12345678'), null);
  });
}
