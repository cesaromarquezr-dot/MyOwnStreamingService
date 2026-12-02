// Central application theme. Keep shared Material defaults here so screens
// can be refactored without duplicating the app-wide design tokens.
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppTheme {
  AppTheme._();

  static final ThemeData dark = _build(Brightness.dark);
  static final ThemeData light = _build(Brightness.light);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF141414) : Colors.white;
    final background =
        isDark ? const Color(0xFF090909) : const Color(0xFFF5F5F7);
    final input = isDark ? const Color(0xFF151515) : const Color(0xFFF0F0F2);
    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.red,
        brightness: brightness,
      ),
      useMaterial3: true,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: isDark ? Colors.white : const Color(0xFF171717),
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: input,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
    );
  }
}

class ClassicThemeController extends ChangeNotifier {
  ClassicThemeController._();

  static final ClassicThemeController instance = ClassicThemeController._();

  String _profileId = 'default';
  String? _loadingProfileId;
  Future<void>? _pendingLoad;
  bool _loaded = false;
  Brightness _brightness = Brightness.dark;

  Brightness get brightness => _brightness;
  bool get isLight => _brightness == Brightness.light;
  ThemeData get theme => isLight ? AppTheme.light : AppTheme.dark;

  Future<void> ensureLoaded(String? profileId) async {
    final normalizedId =
        profileId?.trim().isNotEmpty == true ? profileId!.trim() : 'default';
    if (_profileId == normalizedId && _loaded) return;
    if (_loadingProfileId == normalizedId && _pendingLoad != null) {
      return _pendingLoad;
    }

    _profileId = normalizedId;
    _loaded = false;
    _loadingProfileId = normalizedId;
    final load = _loadProfile(normalizedId);
    _pendingLoad = load;
    try {
      await load;
    } finally {
      if (identical(_pendingLoad, load)) {
        _pendingLoad = null;
        _loadingProfileId = null;
      }
    }
  }

  Future<void> _loadProfile(String profileId) async {
    final preferences = await SharedPreferences.getInstance();
    if (_profileId != profileId) return;
    _brightness =
        preferences.getString('classic_theme_mode_$profileId') == 'light'
            ? Brightness.light
            : Brightness.dark;
    _loaded = true;
    notifyListeners();
  }

  Future<void> toggle({String? profileId}) async {
    await ensureLoaded(profileId ?? _profileId);
    final next = isLight ? Brightness.dark : Brightness.light;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      'classic_theme_mode_$_profileId',
      next == Brightness.light ? 'light' : 'dark',
    );
    _brightness = next;
    notifyListeners();
  }
}
