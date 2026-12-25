import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Lightweight [Cubit] managing [ThemeMode] for optional dark mode (`COM-06`).
///
/// Defaults to [ThemeMode.system] so the app respects the device preference out
/// of the box while letting users toggle light/dark mode explicitly.
class ThemeCubit extends Cubit<ThemeMode> {
  /// Creates a [ThemeCubit] initialized to [ThemeMode.system].
  ThemeCubit() : super(ThemeMode.system);

  /// Switches between light and dark themes based on [currentBrightness].
  void toggleTheme(Brightness currentBrightness) {
    emit(
      currentBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }
}
