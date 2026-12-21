import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class ThemeModeStore {
  Future<ThemeMode?> read();

  Future<void> write(ThemeMode mode);
}

final class SecureThemeModeStore implements ThemeModeStore {
  SecureThemeModeStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'student_learning_theme_mode';
  final FlutterSecureStorage _storage;

  @override
  Future<ThemeMode?> read() async => switch (await _storage.read(key: _key)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => null,
      };

  @override
  Future<void> write(ThemeMode mode) => _storage.write(
        key: _key,
        value: mode.name,
      );
}

final themeModeStoreProvider = Provider<ThemeModeStore>(
  (ref) => SecureThemeModeStore(),
);

/// Supplied before the first Flutter frame in the production composition root.
final initialThemeModeProvider = Provider<ThemeMode?>((ref) => null);

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

final class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final initial = ref.read(initialThemeModeProvider);
    if (initial != null) return initial;
    final store = ref.read(themeModeStoreProvider);
    unawaited(_restore(store));
    return ThemeMode.system;
  }

  Future<void> _restore(ThemeModeStore store) async {
    try {
      final saved = await store.read();
      if (saved != null) state = saved;
    } on Object {
      // A cosmetic preference must never block authentication or app startup.
    }
  }

  Future<void> select(ThemeMode mode) async {
    state = mode;
    try {
      await ref.read(themeModeStoreProvider).write(mode);
    } on Object {
      // Keep the in-memory selection if platform storage is temporarily absent.
    }
  }
}
