import 'package:crewsync/app/app.dart';
import 'package:crewsync/core/storage/token_storage.dart';
import 'package:crewsync/features/auth/data/repositories/auth_fixture_repository.dart';
import 'package:crewsync/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps the real app with the development fixture repository.
Future<InMemoryTokenStorage> pumpCrewSyncApp(
  WidgetTester tester, {
  String? initialToken,
}) async {
  final storage = InMemoryTokenStorage(initialToken);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(
          AuthFixtureRepository(storage, delay: Duration.zero),
        ),
      ],
      child: const CrewSyncApp(),
    ),
  );
  await tester.pumpAndSettle();

  return storage;
}

Future<void> loginWith(
  WidgetTester tester,
  String email, {
  String password = 'password',
}) async {
  await tester.enterText(find.byType(TextFormField).first, email);
  await tester.enterText(find.byType(TextFormField).last, password);
  await tester.tap(find.text('Masuk'));
  await tester.pumpAndSettle();
}
