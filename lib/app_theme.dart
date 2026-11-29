import 'package:flutter/cupertino.dart'
    show CupertinoPageRoute, CupertinoPageTransitionsBuilder;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

abstract final class OnDark {
  static const Color background = Color(0xFF0C1020);
  static const Color surface = Color(0xFF151B2D);
  static const Color surfaceHigh = Color(0xFF202943);
  static const Color outline = Color(0x1FFFFFFF);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFBBC4DA);
  static const Color textTertiary = Color(0xFF8996B7);
  static const Color accentSoft = Color(0xFF292B55);
  static const Color error = Color(0xFFFF8A80);
}

class Palette {
  const Palette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.outline,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accentSoft,
    required this.error,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceHigh;
  final Color outline;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accentSoft;
  final Color error;

  static const Palette dark = Palette(
    brightness: Brightness.dark,
    background: OnDark.background,
    surface: OnDark.surface,
    surfaceHigh: OnDark.surfaceHigh,
    outline: OnDark.outline,
    textPrimary: OnDark.textPrimary,
    textSecondary: OnDark.textSecondary,
    textTertiary: OnDark.textTertiary,
    accentSoft: OnDark.accentSoft,
    error: OnDark.error,
  );

  static const Palette light = Palette(
    brightness: Brightness.light,
    background: Color(0xFFF5F6F8),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFF0F1F5),
    outline: Color(0x16000000),
    textPrimary: Color(0xFF171A2B),
    textSecondary: Color(0xFF454C60),
    textTertiary: Color(0xFF626B80),
    accentSoft: Color(0xFFECEEF5),
    error: Color(0xFFD93025),
  );
}

/// Bundled UI typeface (assets/fonts/, registered in pubspec.yaml).
/// One family for the whole app so screens stop falling back to the
/// platform default (Roboto/SF) voice.
abstract final class AppFont {
  static const String family = 'Manrope';
}

abstract final class AppColors {
  static Palette palette = Palette.dark;

  static Color get background => palette.background;
  static Color get surface => palette.surface;
  static Color get surfaceHigh => palette.surfaceHigh;
  static Color get outline => palette.outline;
  static Color get textPrimary => palette.textPrimary;
  static Color get textSecondary => palette.textSecondary;
  static Color get textTertiary => palette.textTertiary;
  static Color get accentSoft => palette.accentSoft;
  static Color get error => palette.error;

  static const Color accent = Color(0xFF8585FF);

  /// Deepest background shade (below [background]); used by
  /// full-bleed artwork surfaces such as creator pages.
  static const Color backgroundDeep = Color(0xFF090A0E);

  /// Surfaces/text that live on top of media or an always-dark
  /// backdrop (reels overlays, comment sheet). These never flip with
  /// the palette: their context is dark in both themes.
  static const Color onMediaSurface = Color(0xFF1B1D25);
  static const Color onMediaSurfaceHigh = Color(0xFF30333B);
  static const Color onMediaSheet = Color(0xFF111318);
  static const Color onMediaAvatar = Color(0xFF292D36);
  static const Color onMediaOutline = Color(0xFF454957);
  static const Color onMediaBubble = Color(0xB81A1A1D);
  static const Color onMediaText = Color(0xFFE7E8EC);
  static const Color onMediaTextMuted = Color(0xFFD1D3D9);

  /// Creator-page surfaces on [backgroundDeep] (always dark).
  static const Color surfaceOnDeep = Color(0xFF242833);
  static const Color surfaceOnDeepHigh = Color(0xFF343A48);
  static const Color surfaceOnDeepAlt = Color(0xFF242936);
  static const Color outlineOnDeep = Color(0xFF5D6680);
  static const Color coverGradientTop = Color(0xFF343B50);
  static const Color coverGradientMid = Color(0xFF151821);
  static const Color coverFallback = Color(0xFF202431);
  static const Color liveBadge = Color(0xFFE53955);

  /// Strongest sanctioned black scrim over artwork/video.
  static const Color scrimStrong = Color(0x99000000);

  /// Media scrims over video/artwork (reels overlays, shadows,
  /// gradient stops). Named by their alpha byte so the value is
  /// readable at the call site; these never flip with the palette
  /// because their context (video) is dark in both themes.
  static const Color scrimBlack16 = Color(0x16000000);
  static const Color scrimBlack26 = Color(0x26000000);
  static const Color scrimBlack33 = Color(0x33000000);
  static const Color scrimBlack46 = Color(0x46000000);
  static const Color scrimBlack59 = Color(0x59000000);
  static const Color scrimBlack66 = Color(0x66000000);
  static const Color scrimBlack80 = Color(0x80000000);
  static const Color scrimBlack8C = Color(0x8C000000);
  static const Color scrimBlackAA = Color(0xAA000000);
  static const Color scrimBlackB3 = Color(0xB3000000);
  static const Color scrimWhite33 = Color(0x33FFFFFF);
  static const Color scrimWhite40 = Color(0x40FFFFFF);
  static const Color scrimWhite66 = Color(0x66FFFFFF);
  static const Color scrimWhite99 = Color(0x99FFFFFF);

  /// Translucent fill of the floating bottom dock (Liquid Glass
  /// tint). Consumed by GlassSurface as its tint, so the bar and
  /// any future glass surface share one sanctioned fill per theme.
  static Color get barGlass => palette.brightness == Brightness.dark
      ? const Color(0xD21A2040)
      : const Color(0xE8F5F6F8);

  /// iOS segmented-control thumb in dark mode (system gray);
  /// in light mode the thumb is plain white per platform convention.
  static const Color segmentedThumbDark = Color(0xFF636366);

  /// The only sanctioned brand gradient: a restrained indigo→ink
  /// wash for hero/featured surfaces (absorbed from the retired
  /// design_tokens.dart VxBrand so this file is the single system).
  static const LinearGradient heroWash = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1B1E3D), Color(0xFF0C1020)],
  );

  /// Windows desktop chrome surfaces (app_button.dart).
  static const Color desktopSurface = Color(0xFF252A3A);
  static const Color desktopOutline = Color(0xFF454B64);

  static Color get accentStrong => palette.brightness == Brightness.light
      ? const Color(0xFF555FB8)
      : const Color(0xFF5968D8);
  static Color get accentForeground =>
      palette.brightness == Brightness.light ? accentStrong : accent;
  static const Color accentBlue = Color(0xFF7695FF);
  static const Color accentViolet = Color(0xFF9A86FF);
  static const Color accentIndigo = Color(0xFF777EF5);
  static const Color accentMuted = Color(0xFF8795C8);

  static const Color star = Color(0xFFFFC857);

  // Semantic status + state tokens (design system completion).
  static const Color success = Color(0xFF4CC38A);
  static const Color warning = Color(0xFFFFB224);
  static const Color errorColor = Color(0xFFFF8A80);
  static Color get divider => palette.outline;
  static Color get disabledForeground => palette.textTertiary;
  static const Color focusRing = Color(0xFFF7F8FF);
}

abstract final class Gaps {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// The single radii family. One descending scale with role names —
/// pick by the surface's role, never by copying a number:
/// pill (chips/tracks) > hero (hero cards) > dock (floating bar) >
/// large (sheets/panels) > medium (dialogs, mini player) > sheet
/// (badges, tiles, option rows) > card (content cards) > button /
/// field (controls). button and field intentionally share 16: they
/// are distinct roles (actions vs inputs) on the same step.
abstract final class Radii {
  static const double pill = 999;
  static const double hero = 28;

  /// Floating bottom dock radius. Nested elements derive theirs
  /// from this minus their inset so the shapes stay concentric
  /// (Apple's harmony rule): indicator = dock − dock padding.
  static const double dock = 27;
  static const double large = 26;
  static const double medium = 22;
  static const double sheet = 20;
  static const double card = 18;
  static const double button = 16;
  static const double field = 16;
}

abstract final class Motion {
  static const Duration quick = Duration(milliseconds: 120);

  /// Short structural swaps (switcher swaps, container resizes,
  /// scroll settles) that sit between [quick] and [normal].
  static const Duration micro = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 220);
  static const Duration fade = Duration(milliseconds: 320);
  static const Duration scroll = Duration(milliseconds: 260);
  static const Curve curve = Curves.easeOutCubic;
}

extension UiScale on BuildContext {
  bool get isPhone => MediaQuery.sizeOf(this).shortestSide < 600;

  double get uiScale =>
      (MediaQuery.sizeOf(this).shortestSide / 390).clamp(0.9, 1.25).toDouble();

  double s(double value) => value * uiScale;

  double get hMargin => isPhone ? 16 : 24;

  EdgeInsets get safe => MediaQuery.viewPaddingOf(this);
}

int videoGridColumns(BuildContext context) => context.isPhone ? 2 : 3;

class TextSet {
  const TextSet(this.palette);

  final Palette palette;

  TextStyle get display => TextStyle(
        fontFamily: AppFont.family,
        fontSize: 28,
        height: 1.12,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: palette.textPrimary,
      );

  TextStyle get headline => TextStyle(
        fontFamily: AppFont.family,
        fontSize: 21,
        height: 1.18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: palette.textPrimary,
      );

  TextStyle get title => TextStyle(
        fontFamily: AppFont.family,
        fontSize: 16,
        height: 1.25,
        fontWeight: FontWeight.w600,
        color: palette.textPrimary,
      );

  TextStyle get cardTitle => TextStyle(
        fontFamily: AppFont.family,
        fontSize: 15,
        height: 1.25,
        fontWeight: FontWeight.w600,
        color: palette.textPrimary,
      );

  TextStyle get body => TextStyle(
        fontFamily: AppFont.family,
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w400,
        color: palette.textSecondary,
      );

  TextStyle get label => TextStyle(
        fontFamily: AppFont.family,
        fontSize: 14,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: palette.textPrimary,
      );

  TextStyle get caption => TextStyle(
        fontFamily: AppFont.family,
        fontSize: 12,
        height: 1.3,
        fontWeight: FontWeight.w500,
        color: palette.textTertiary,
      );

  TextStyle get overline => TextStyle(
        fontFamily: AppFont.family,
        fontSize: 11,
        height: 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.4,
        color: AppColors.accentForeground,
      );
}

abstract final class AppText {
  static TextSet get _set => TextSet(AppColors.palette);

  static TextStyle get display => _set.display;
  static TextStyle get headline => _set.headline;
  static TextStyle get title => _set.title;
  static TextStyle get cardTitle => _set.cardTitle;
  static TextStyle get body => _set.body;
  static TextStyle get label => _set.label;
  static TextStyle get caption => _set.caption;
  static TextStyle get overline => _set.overline;
}

/// TV type scale (10-foot UI): text is read from ~3m, so sizes sit
/// above the phone scale. Absorbed from the retired
/// design_tokens.dart (VxType) — app_theme.dart is now the single
/// design system; there is no second token layer.
abstract final class TvType {
  static const double sectionTitle = 20;
  static const double cardTitle = 17;
  static const double body = 16;
  static const double metadata = 14;
}

const TextSet darkText = TextSet(Palette.dark);

ThemeData buildAppTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? Palette.dark : Palette.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: AppFont.family,
    scaffoldBackgroundColor: p.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: brightness,
      surface: p.surface,
    ),
    splashFactory: NoSplash.splashFactory,
    visualDensity: VisualDensity.standard,
    iconTheme: IconThemeData(
      size: 20,
      opticalSize: 20,
      color: p.textSecondary,
    ),
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: AppFont.family,
      bodyColor: p.textPrimary,
      displayColor: p.textPrimary,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      foregroundColor: p.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: AppFont.family,
        color: p.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
        iconSize: const WidgetStatePropertyAll(20),
        shape: const WidgetStatePropertyAll(CircleBorder()),
        overlayColor: WidgetStatePropertyAll(
          AppColors.accent.withValues(alpha: 0.10),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      isDense: true,
      fillColor: p.surfaceHigh,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: TextStyle(fontFamily: AppFont.family, color: p.textTertiary),
      labelStyle: TextStyle(fontFamily: AppFont.family, color: p.textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.field),
        borderSide: BorderSide(color: p.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.field),
        borderSide: BorderSide(color: p.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.field),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.field),
        borderSide: BorderSide(color: p.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.field),
        borderSide: BorderSide(color: p.error, width: 1.4),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      titleTextStyle: TextSet(p).title,
      contentTextStyle: TextSet(p).body,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: p.textTertiary.withValues(alpha: 0.5),
      modalBackgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.hero)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 14,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: p.outline),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.accent,
      selectionColor: AppColors.accent.withValues(alpha: 0.24),
      selectionHandleColor: AppColors.accentStrong,
    ),
    dividerTheme: DividerThemeData(color: p.outline, thickness: 1, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.accent,
      linearTrackColor: Color(0x263D4770),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.accentStrong
            : null,
      ),
      trackColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.accent.withValues(alpha: 0.35)
            : null,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.accent,
      thumbColor: AppColors.accentStrong,
      overlayColor: AppColors.accent.withValues(alpha: 0.12),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: ZoomPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.fuchsia: ZoomPageTransitionsBuilder(),
      },
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.brightness == Brightness.dark
          ? OnDark.surfaceHigh
          : const Color(0xFF292F49),
      contentTextStyle: const TextStyle(
        fontFamily: AppFont.family,
        fontSize: 14,
        color: Colors.white,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.button),
      ),
    ),
  );
}

Route<T> adaptivePageRoute<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  RouteSettings? settings,
}) {
  final platform = Theme.of(context).platform;
  if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
    return CupertinoPageRoute<T>(builder: builder, settings: settings);
  }
  return MaterialPageRoute<T>(builder: builder, settings: settings);
}

class FadePageRoute<T> extends PageRouteBuilder<T> {
  FadePageRoute({required WidgetBuilder builder})
      : super(
          pageBuilder: (context, _, __) => builder(context),
          transitionDuration: const Duration(milliseconds: 380),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          transitionsBuilder: (context, animation, _, child) => FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Motion.curve,
              reverseCurve: Curves.easeIn,
            ),
            child: child,
          ),
        );
}

ScrollPhysics nativeScrollPhysics(
  BuildContext context, {
  bool alwaysScrollable = false,
}) {
  final platform = Theme.of(context).platform;
  final isCupertino =
      platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
  if (!alwaysScrollable) {
    return isCupertino
        ? const BouncingScrollPhysics()
        : const ClampingScrollPhysics();
  }
  return isCupertino
      ? const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics())
      : const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics());
}

class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => <PointerDeviceKind>{
        ...super.dragDevices,
        PointerDeviceKind.mouse,
      };

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) =>
      child;
}
