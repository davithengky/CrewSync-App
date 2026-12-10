import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/test_app.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('id_ID');
  });

  testWidgets('shows the login form when there is no session', (tester) async {
    await pumpCrewSyncApp(tester);

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Lupa Password?'), findsOneWidget);
  });

  testWidgets('validates empty email and password', (tester) async {
    await pumpCrewSyncApp(tester);

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);
  });

  testWidgets('shows an inline error for invalid credentials', (tester) async {
    await pumpCrewSyncApp(tester);

    await loginWith(tester, 'employee@crewsync.test', password: 'salah');

    expect(find.text('Email atau password salah.'), findsOneWidget);
    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('persists the token and opens the employee dashboard', (
    tester,
  ) async {
    final storage = await pumpCrewSyncApp(tester);

    await loginWith(tester, 'employee@crewsync.test');

    expect(find.widgetWithText(AppBar, 'Dashboard Karyawan'), findsOneWidget);
    expect(find.text('Beranda'), findsWidgets);
    expect(await storage.readToken(), 'dev-token-employee');
  });

  testWidgets('redirects each role to its own dashboard', (tester) async {
    const cases = {
      'owner@crewsync.test': 'Dashboard Owner',
      'hr@crewsync.test': 'Dashboard HR',
      'supervisor@crewsync.test': 'Dashboard Supervisor',
      'employee@crewsync.test': 'Dashboard Karyawan',
    };

    for (final entry in cases.entries) {
      await pumpCrewSyncApp(tester);
      await loginWith(tester, entry.key);
      expect(find.widgetWithText(AppBar, entry.value), findsOneWidget);
    }
  });

  testWidgets('restores a valid stored session on splash', (tester) async {
    await pumpCrewSyncApp(tester, initialToken: 'dev-token-supervisor');

    expect(find.widgetWithText(AppBar, 'Dashboard Supervisor'), findsOneWidget);
    expect(find.text('Welcome Back'), findsNothing);
  });

  testWidgets('discards an invalid stored token and returns to login', (
    tester,
  ) async {
    final storage = await pumpCrewSyncApp(
      tester,
      initialToken: 'dev-token-invalid',
    );

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(await storage.readToken(), isNull);
  });

  testWidgets('logout returns to login and clears the token', (tester) async {
    final storage = await pumpCrewSyncApp(tester);
    await loginWith(tester, 'owner@crewsync.test');

    // Navigate to "More" (Lainnya) tab to access logout button
    await tester.tap(find.text('Lainnya').last);
    await tester.pumpAndSettle();

    // Tap the logout button
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();

    // Confirm logout in the dialog
    await tester.tap(find.widgetWithText(TextButton, 'Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(await storage.readToken(), isNull);
  });
}
