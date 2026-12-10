import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/test_app.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('id_ID');
  });

  testWidgets('opens the forgot password screen from login', (tester) async {
    await pumpCrewSyncApp(tester);

    await tester.tap(find.text('Lupa Password?'));
    await tester.pumpAndSettle();

    expect(find.text('Reset Password'), findsOneWidget);
    expect(find.text('Kirim Instruksi'), findsOneWidget);
    expect(find.text('Kembali ke Login'), findsOneWidget);
  });

  testWidgets('validates an empty email', (tester) async {
    await pumpCrewSyncApp(tester);
    await tester.tap(find.text('Lupa Password?'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kirim Instruksi'));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib diisi.'), findsOneWidget);
  });

  testWidgets('shows the API failure instead of a fake success', (
    tester,
  ) async {
    await pumpCrewSyncApp(tester);
    await tester.tap(find.text('Lupa Password?'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'owner@crewsync.test',
    );
    await tester.tap(find.text('Kirim Instruksi'));
    await tester.pumpAndSettle();

    expect(find.text('Instruksi Terkirim'), findsNothing);
    expect(find.textContaining('belum tersedia'), findsOneWidget);
  });

  testWidgets('back to login returns to the login screen', (tester) async {
    await pumpCrewSyncApp(tester);
    await tester.tap(find.text('Lupa Password?'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kembali ke Login'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
