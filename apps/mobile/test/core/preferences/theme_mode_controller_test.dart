import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/core/preferences/theme_mode_controller.dart';

void main() {
  test('restores and persists a real device-local theme choice', () async {
    final store = _MemoryThemeModeStore(ThemeMode.dark);
    final container = ProviderContainer(
      overrides: [themeModeStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.system);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(themeModeProvider), ThemeMode.dark);

    await container.read(themeModeProvider.notifier).select(ThemeMode.light);
    expect(container.read(themeModeProvider), ThemeMode.light);
    expect(store.saved, ThemeMode.light);
  });

  test('uses preloaded dark mode on the first frame and persists system mode',
      () async {
    final store = _MemoryThemeModeStore(ThemeMode.dark);
    final container = ProviderContainer(overrides: [
      themeModeStoreProvider.overrideWithValue(store),
      initialThemeModeProvider.overrideWithValue(ThemeMode.dark),
    ]);
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.dark);
    await container.read(themeModeProvider.notifier).select(ThemeMode.system);
    expect(container.read(themeModeProvider), ThemeMode.system);
    expect(store.saved, ThemeMode.system);
  });
}

final class _MemoryThemeModeStore implements ThemeModeStore {
  _MemoryThemeModeStore(this.saved);

  ThemeMode? saved;

  @override
  Future<ThemeMode?> read() async => saved;

  @override
  Future<void> write(ThemeMode mode) async => saved = mode;
}
