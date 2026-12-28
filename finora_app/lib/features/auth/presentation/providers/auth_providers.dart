import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/token_storage.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthUser {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.phone,
    this.email,
    this.persona = 'Personal',
  });

  final String id;
  final String fullName;
  final String phone;
  final String? email;
  final String persona;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['name'] ?? 'FINORA User').toString(),
      phone: (json['phone'] ?? json['mobile'] ?? '').toString(),
      email: json['email'] as String?,
      persona: (json['persona'] ?? 'Personal').toString(),
    );
  }
}

class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  final AuthStatus status;
  final AuthUser? user;
  final bool isLoading;
  final String? errorMessage;

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(bootstrap);
    return const AuthState();
  }

  Future<void> bootstrap() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final tokens = await ref.read(tokenStorageProvider).readTokens();
      if (tokens == null) {
        state = const AuthState(status: AuthStatus.unauthenticated);
        return;
      }

      final res = await ref.read(apiClientProvider).get('/auth/me/');
      final raw = res.data;
      final map = raw is Map<String, dynamic>
          ? (raw['user'] is Map<String, dynamic>
              ? raw['user'] as Map<String, dynamic>
              : raw)
          : const <String, dynamic>{};

      state = AuthState(
        status: AuthStatus.authenticated,
        user: AuthUser.fromJson(map),
      );
    } catch (_) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await ref.read(apiClientProvider).post(
        '/auth/login/',
        skipAuth: true,
        data: {
          'identifier': identifier.trim(),
          'password': password,
        },
      );

      final data = res.data is Map<String, dynamic>
          ? res.data as Map<String, dynamic>
          : const <String, dynamic>{};
      final tokens = data['tokens'] is Map<String, dynamic>
          ? data['tokens'] as Map<String, dynamic>
          : data;
      final access = (tokens['access'] ?? data['access']) as String?;
      final refresh = (tokens['refresh'] ?? data['refresh']) as String?;

      if (access != null &&
          access.isNotEmpty &&
          refresh != null &&
          refresh.isNotEmpty) {
        await ref
            .read(tokenStorageProvider)
            .saveTokens(access: access, refresh: refresh);
      }

      final userMap = data['user'] is Map<String, dynamic>
          ? data['user'] as Map<String, dynamic>
          : data;

      state = AuthState(
        status: AuthStatus.authenticated,
        user: AuthUser.fromJson(userMap),
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to sign in right now.',
      );
      return false;
    }
  }

  Future<void> forceSessionExpired() async {
    await ref.read(tokenStorageProvider).clear();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final tokens = await ref.read(tokenStorageProvider).readTokens();
      if (tokens != null) {
        await ref.read(apiClientProvider).post(
          '/auth/logout/',
          data: {'refresh': tokens.refresh},
        );
      }
    } finally {
      await ref.read(tokenStorageProvider).clear();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> register({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await ref.read(apiClientProvider).post(
        '/auth/register/',
        skipAuth: true,
        data: {
          'full_name': fullName.trim(),
          'phone': phone.trim(),
          'email': email.trim(),
          'password': password,
        },
      );

      final data = res.data is Map<String, dynamic>
          ? res.data as Map<String, dynamic>
          : const <String, dynamic>{};
      final tokens = data['tokens'] is Map<String, dynamic>
          ? data['tokens'] as Map<String, dynamic>
          : data;
      final access = (tokens['access'] ?? data['access']) as String?;
      final refresh = (tokens['refresh'] ?? data['refresh']) as String?;

      if (access != null &&
          access.isNotEmpty &&
          refresh != null &&
          refresh.isNotEmpty) {
        await ref
            .read(tokenStorageProvider)
            .saveTokens(access: access, refresh: refresh);
        final userMap = data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : data;
        state = AuthState(
          status: AuthStatus.authenticated,
          user: AuthUser.fromJson(userMap),
        );
      } else {
        state = state.copyWith(isLoading: false, clearError: true);
      }
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to register right now.',
      );
      return false;
    }
  }

  Future<bool> requestOtp({
    required String destination,
    required String purpose,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref.read(apiClientProvider).post(
        '/auth/otp/request/',
        skipAuth: true,
        data: {
          'destination': destination.trim(),
          'purpose': purpose,
        },
      );
      state = state.copyWith(isLoading: false, clearError: true);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to send OTP right now.',
      );
      return false;
    }
  }

  Future<bool> verifyOtp({
    required String destination,
    required String otp,
    required String purpose,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await ref.read(apiClientProvider).post(
        '/auth/otp/verify/',
        skipAuth: true,
        data: {
          'destination': destination.trim(),
          'otp': otp.trim(),
          'purpose': purpose,
        },
      );

      final data = res.data is Map<String, dynamic>
          ? res.data as Map<String, dynamic>
          : const <String, dynamic>{};
      final tokens = data['tokens'] is Map<String, dynamic>
          ? data['tokens'] as Map<String, dynamic>
          : data;
      final access = (tokens['access'] ?? data['access']) as String?;
      final refresh = (tokens['refresh'] ?? data['refresh']) as String?;

      if (access != null &&
          access.isNotEmpty &&
          refresh != null &&
          refresh.isNotEmpty) {
        await ref
            .read(tokenStorageProvider)
            .saveTokens(access: access, refresh: refresh);
      }

      await bootstrap();
      state = state.copyWith(isLoading: false, clearError: true);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to verify OTP right now.',
      );
      return false;
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
