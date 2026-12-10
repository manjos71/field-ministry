import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/database_service.dart';
import '../design/app_theme.dart';

// Predefined theme colors (like Google Sheets)
class ThemeColors {
  static const List<Color> predefinedColors = [
    Color(0xFF607D8B), // Default - Cinza/Petróleo
    Color(0xFFEF5350), // Vermelho
    Color(0xFF8D6E63), // Marrom
    Color(0xFF6D4C41), // Marrom escuro
    Color(0xFF66BB6A), // Verde
    Color(0xFF42A5F5), // Azul
    Color(0xFF26C6DA), // Ciano
    Color(0xFFAB47BC), // Roxo
  ];

  static Color fromValue(int value) {
    return Color(value);
  }
}

// Custom Colors Notifier
class CustomColorsNotifier extends StateNotifier<List<Color>> {
  CustomColorsNotifier() : super([]) {
    _loadCustomColors();
  }

  Future<void> _loadCustomColors() async {
    try {
      final db = await DatabaseService.getInstance();
      final colors = db.getSetting<List<dynamic>>('custom_colors');
      if (colors != null) {
        state = colors.map((c) => Color(c as int)).toList();
      }
    } catch (_) {}
  }

  Future<void> addColor(Color color) async {
    if (state.contains(color)) return;
    state = [...state, color];
    await _save();
  }

  Future<void> removeColor(Color color) async {
    state = state.where((c) => c.value != color.value).toList();
    await _save();
  }

  Future<void> _save() async {
    try {
      final db = await DatabaseService.getInstance();
      await db.saveSetting('custom_colors', state.map((c) => c.value).toList());
    } catch (_) {}
  }
}

// Theme Notifier
class ThemeNotifier extends StateNotifier<Color> {
  final Ref _ref;

  ThemeNotifier(this._ref) : super(ThemeColors.predefinedColors[0]) {
    _loadThemeColor();
  }

  Future<void> _loadThemeColor() async {
    try {
      final db = await DatabaseService.getInstance();
      final colorValue = db.getSetting<int>('theme_color');
      if (colorValue != null) {
        state = ThemeColors.fromValue(colorValue);
      }
    } catch (_) {
      // Keep default
    }
  }

  Future<void> setColor(Color color) async {
    state = color;
    try {
      final db = await DatabaseService.getInstance();
      await db.saveSetting('theme_color', color.value);
    } catch (_) {
      // Ignore save errors
    }
  }
}

// Theme Mode Notifier
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.system) {
    _loadThemeMode();
  }

  Future<void> _loadThemeMode() async {
    try {
      final db = await DatabaseService.getInstance();
      final modeStr = db.getSetting<String>('theme_mode');
      if (modeStr != null) {
        state = ThemeMode.values.firstWhere(
          (e) => e.toString() == modeStr,
          orElse: () => ThemeMode.system,
        );
      }
    } catch (_) {
      // Keep default
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    try {
      final db = await DatabaseService.getInstance();
      await db.saveSetting('theme_mode', mode.toString());
    } catch (_) {
      // Ignore
    }
  }
}

// Provider
final themeColorProvider = StateNotifierProvider<ThemeNotifier, Color>((ref) {
  return ThemeNotifier(ref);
});

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

final customColorsProvider =
    StateNotifierProvider<CustomColorsNotifier, List<Color>>((ref) {
  return CustomColorsNotifier();
});

// Light Theme Provider
final lightThemeProvider = Provider<ThemeData>((ref) {
  final themeColor = ref.watch(themeColorProvider);
  return _buildTheme(themeColor, Brightness.light);
});

// Dark Theme Provider
final darkThemeProvider = Provider<ThemeData>((ref) {
  final themeColor = ref.watch(themeColorProvider);
  return _buildTheme(themeColor, Brightness.dark);
});

// Helper to build theme
/// O visual completo vive em lib/design/app_theme.dart.
ThemeData _buildTheme(Color themeColor, Brightness brightness) =>
    buildAppTheme(themeColor, brightness);

// Language Provider
class LanguageNotifier extends StateNotifier<Locale?> {
  LanguageNotifier() : super(null) {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    try {
      final db = await DatabaseService.getInstance();
      final langCode = db.getSetting<String>('app_language');
      if (langCode != null && langCode.isNotEmpty) {
        state = Locale(langCode);
      }
    } catch (_) {
      // Keep null (system default)
    }
  }

  Future<void> setLanguage(Locale? locale) async {
    state = locale;
    try {
      final db = await DatabaseService.getInstance();
      await db.saveSetting('app_language', locale?.languageCode);
    } catch (_) {
      // Ignore
    }
  }
}

final languageProvider =
    StateNotifierProvider<LanguageNotifier, Locale?>((ref) {
  return LanguageNotifier();
});
