import 'package:crewsync/core/network/api_exception.dart';
import 'package:crewsync/core/storage/token_storage.dart';
import 'package:crewsync/features/auth/data/models/app_user.dart';
import 'package:crewsync/features/auth/data/models/auth_session.dart';
import 'package:crewsync/features/auth/data/repositories/auth_fixture_repository.dart';
import 'package:crewsync/features/auth/data/repositories/auth_repository.dart';
import 'package:crewsync/features/auth/domain/auth_state.dart';
import 'package:crewsync/features/auth/presentation/providers/auth_providers.dart';
import 'package:crewsync/shared/models/role.dart';
import 'package:crewsync/shared/providers/session_events.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late InMemoryTokenStorage storage;
  late ProviderContainer container;

  setUp(() {
    storage = InMemoryTokenStorage();
    container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(
          AuthFixtureRepository(storage, delay: Duration.zero),
        ),
      ],
    );
    addTearDown(container.dispose);
  });

  AuthController controller() =>
      container.read(authControllerProvider.notifier);
  AuthState authState() => container.read(authControllerProvider);

  group('bootstrap', () {
    test('reports unauthenticated when no token is stored', () async {
      await controller().bootstrap();
      expect(authState().status, AuthStatus.unauthenticated);
    });

    test('restores a session from a stored fixture token', () async {
      await storage.saveToken('dev-token-supervisor');

      await controller().bootstrap();

      expect(authState().status, AuthStatus.authenticated);
      expect(authState().user?.role, UserRole.supervisor);
      expect(authState().user?.email, 'supervisor@crewsync.test');
    });

    test('clears an unknown token and stays unauthenticated', () async {
      await storage.saveToken('dev-token-unknown');

      await controller().bootstrap();

      expect(authState().status, AuthStatus.unauthenticated);
      expect(await storage.readToken(), isNull);
    });
  });

  group('login', () {
    test('authenticates a demo account and persists the token', () async {
      final success = await controller().login(
        email: 'employee@crewsync.test',
        password: 'password',
      );

      expect(success, isTrue);
      expect(authState().status, AuthStatus.authenticated);
      expect(authState().user?.role, UserRole.employee);
      expect(await storage.readToken(), 'dev-token-employee');
    });

    test('rejects invalid credentials without persisting a token', () async {
      final success = await controller().login(
        email: 'employee@crewsync.test',
        password: 'salah',
      );

      expect(success, isFalse);
      expect(authState().errorMessage, contains('salah'));
      expect(await storage.readToken(), isNull);
    });

    test('trims the email before authenticating', () async {
      final success = await controller().login(
        email: '  hr@crewsync.test  ',
        password: 'password',
      );

      expect(success, isTrue);
      expect(authState().user?.role, UserRole.hr);
    });
  });

  group('profile', () {
    setUp(() async {
      await controller().login(
        email: 'owner@crewsync.test',
        password: 'password',
      );
    });

    test('updates the current user name and phone', () async {
      final success = await controller().updateProfile(
        name: 'Budi Santoso Baru',
        phone: '081299998888',
      );

      expect(success, isTrue);
      expect(authState().user?.name, 'Budi Santoso Baru');
      expect(authState().user?.phone, '081299998888');
    });

    test('rejects an incorrect current password', () async {
      final success = await controller().changePassword(
        currentPassword: 'wrong',
        newPassword: 'passwordbaru',
        confirmation: 'passwordbaru',
      );

      expect(success, isFalse);
      expect(authState().fieldErrors['current_password'], isNotEmpty);
    });

    test('accepts a valid password change', () async {
      final success = await controller().changePassword(
        currentPassword: 'password',
        newPassword: 'passwordbaru',
        confirmation: 'passwordbaru',
      );

      expect(success, isTrue);
    });
  });

  group('logout', () {
    test('clears the session and token', () async {
      await controller().login(
        email: 'owner@crewsync.test',
        password: 'password',
      );

      await controller().logout();

      expect(authState().status, AuthStatus.unauthenticated);
      expect(authState().user, isNull);
      expect(await storage.readToken(), isNull);
    });

    test('clears the local session when the logout request fails', () async {
      final offline = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(_OfflineLogoutRepository()),
        ],
      );
      addTearDown(offline.dispose);

      await storage.saveToken('dev-token-owner');
      await offline.read(authControllerProvider.notifier).bootstrap();
      await offline.read(authControllerProvider.notifier).logout();

      expect(
        offline.read(authControllerProvider).status,
        AuthStatus.unauthenticated,
      );
      expect(await storage.readToken(), isNull);
    });
  });

  group('session expiry', () {
    test('clears the session when a 401 event is broadcast', () async {
      await controller().login(
        email: 'supervisor@crewsync.test',
        password: 'password',
      );

      container.read(sessionEventsProvider).notifyExpired();
      await pumpEventQueue();

      expect(authState().status, AuthStatus.unauthenticated);
      expect(authState().user, isNull);
      expect(
        authState().errorMessage,
        'Sesi Anda telah berakhir. Silakan masuk kembali.',
      );
      expect(await storage.readToken(), isNull);
    });
  });
}

/// Simulates an unreachable server: sessions restore, but logout fails.
class _OfflineLogoutRepository implements AuthRepository {
  static const AppUser _user = AppUser(
    id: 1,
    name: 'Budi Santoso',
    email: 'owner@crewsync.test',
    role: UserRole.owner,
  );

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async => const AuthSession(token: 'dev-token-owner', user: _user);

  @override
  Future<AppUser> me() async => _user;

  @override
  Future<void> logout() async {
    throw const ApiException(
      message: 'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
    );
  }

  @override
  Future<void> forgotPassword({required String email}) async {}

  @override
  Future<AppUser> updateProfile({required String name, String? phone}) async =>
      _user;

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmation,
  }) async {}
}
