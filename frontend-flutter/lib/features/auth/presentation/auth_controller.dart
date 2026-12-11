import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/core/network/dio_client.dart';
import 'package:truck_see/core/storage/secure_token_storage.dart';
import 'package:truck_see/features/auth/data/auth_repository.dart';
import 'package:truck_see/features/auth/domain/auth_models.dart';

class AuthController extends AsyncNotifier<AuthUser?> {
  @override
  Future<AuthUser?> build() async {
    ref.listen<int>(sessionExpiredSignalProvider, (prev, next) {
      if (prev != null && next != prev) {
        state = const AsyncData(null);
      }
    });

    final tokenStorage = ref.read(tokenStorageProvider);
    final accessToken = await tokenStorage.getAccessToken();
    if (accessToken == null || accessToken.isEmpty) {
      return null;
    }

    try {
      return await ref.read(authRepositoryProvider).getCurrentUser();
    } catch (_) {
      await tokenStorage.clearTokens();
      return null;
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final storage = ref.read(tokenStorageProvider);

    final session = await repo.login(email: email, password: password);
    await storage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    state = AsyncData(session.user);
  }

  Future<void> register(RegisterPayload payload) async {
    final repo = ref.read(authRepositoryProvider);
    final storage = ref.read(tokenStorageProvider);

    final session = await repo.register(payload);
    await storage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    state = AsyncData(session.user);
  }

  Future<void> logout() async {
    final repo = ref.read(authRepositoryProvider);
    final storage = ref.read(tokenStorageProvider);

    final refreshToken = await storage.getRefreshToken();
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await repo.logout(refreshToken);
    }
    await storage.clearTokens();
    state = const AsyncData(null);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthUser?>(AuthController.new);
