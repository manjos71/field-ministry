import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

/// Sistema de design: estética HIG/visionOS (Liquid Glass), Inter com
/// tracking justo, bordas squircle concêntricas e movimento com mola.
ThemeData buildAppTheme(Color accent, Brightness brightness) {
  final isDark = brightness == Brightness.dark;

  // Neutros no estilo iOS (grouped background / label / secondaryLabel).
  final bg = isDark ? const Color(0xFF09090B) : const Color(0xFFF2F2F7);
  final surface = isDark ? const Color(0xFF1C1C21) : Colors.white;
  final onSurface = isDark ? const Color(0xFFF5F5F7) : const Color(0xFF1C1C1E);
  final secondary = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF6E6E73);
  final separator = onSurface.withValues(alpha: isDark ? 0.10 : 0.09);

  final base = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  );
  final onAccent =
      ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
          ? Colors.white
          : const Color(0xFF111114);
  final scheme = base.copyWith(
    primary: accent,
    onPrimary: onAccent,
    surface: surface,
    onSurface: onSurface,
    onSurfaceVariant: secondary,
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: isDark ? const Color(0xFF0E0E11) : Colors.white,
    surfaceContainerLow: isDark ? const Color(0xFF141417) : const Color(0xFFF7F7FA),
    surfaceContainer: isDark ? const Color(0xFF1A1A1E) : const Color(0xFFEFEFF4),
    surfaceContainerHigh: isDark ? const Color(0xFF222227) : const Color(0xFFE8E8ED),
    surfaceContainerHighest: isDark ? const Color(0xFF2A2A30) : const Color(0xFFE1E1E7),
    outline: onSurface.withValues(alpha: 0.18),
    outlineVariant: separator,
    shadow: Colors.black,
  );

  final text = _textTheme(onSurface, secondary);
  final glass = isDark ? GlassTokens.dark(accent) : GlassTokens.light(accent);

  RoundedSuperellipseBorder sq(double r, [BorderSide side = BorderSide.none]) =>
      RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(r), side: side);

  final buttonText = text.labelLarge!;
  const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
  final fieldFill = onSurface.withValues(alpha: isDark ? 0.07 : 0.05);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'Inter',
    textTheme: text,
    primaryTextTheme: text,
    scaffoldBackgroundColor: bg,
    canvasColor: bg,
    dividerColor: separator,
    splashFactory: NoSplash.splashFactory,
    highlightColor: onSurface.withValues(alpha: 0.05),
    hoverColor: onSurface.withValues(alpha: 0.04),
    focusColor: accent.withValues(alpha: 0.12),
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    extensions: [glass],

    // Transições fluidas (deslize com gesto de voltar, estilo iOS).
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
      },
    ),

    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: Gaps.screen,
      toolbarHeight: 64,
      iconTheme: IconThemeData(color: onSurface, size: 24),
      actionsIconTheme: IconThemeData(color: accent, size: 24),
      titleTextStyle: text.headlineSmall!.copyWith(fontWeight: FontWeight.w700),
      systemOverlayStyle: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
    ),

    // Cartões: vidro simulado (sem blur), borda especular e squircle 24.
    cardTheme: CardThemeData(
      color: glass.fill,
      surfaceTintColor: Colors.transparent,
      shadowColor: glass.shadow,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      clipBehavior: Clip.antiAlias,
      shape: sq(Radii.xl, BorderSide(color: glass.border, width: 1)),
    ),

    // Diálogos e folhas: o desfoque real vem de showGlassDialog/showGlassSheet.
    dialogTheme: DialogThemeData(
      backgroundColor: isDark
          ? const Color(0xFF1C1C21).withValues(alpha: 0.86)
          : Colors.white.withValues(alpha: 0.86),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: sq(Radii.xxl, BorderSide(color: glass.border, width: 1)),
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyMedium,
      insetPadding: const EdgeInsets.symmetric(horizontal: Gaps.xl, vertical: Gaps.xl),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: glass.fillStrong,
      modalBackgroundColor: isDark
          ? const Color(0xFF1C1C21).withValues(alpha: 0.94)
          : Colors.white.withValues(alpha: 0.96),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalElevation: 0,
      showDragHandle: true,
      dragHandleColor: onSurface.withValues(alpha: 0.22),
      dragHandleSize: const Size(38, 5),
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xxl)),
      ),
    ),

    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: glass.fillStrong,
      surfaceTintColor: Colors.transparent,
      indicatorColor: accent.withValues(alpha: 0.16),
      indicatorShape: const StadiumBorder(),
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => text.labelSmall!.copyWith(
          color: s.contains(WidgetState.selected) ? accent : secondary,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: onAccent,
        disabledBackgroundColor: onSurface.withValues(alpha: 0.08),
        disabledForegroundColor: onSurface.withValues(alpha: 0.32),
        elevation: 0,
        minimumSize: const Size(64, 50),
        padding: buttonPadding,
        textStyle: buttonText,
        shape: sq(Radii.md),
        animationDuration: Motion.fast,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: glass.fill,
        foregroundColor: accent,
        surfaceTintColor: Colors.transparent,
        shadowColor: glass.shadow,
        elevation: 0,
        minimumSize: const Size(64, 50),
        padding: buttonPadding,
        textStyle: buttonText,
        shape: sq(Radii.md, BorderSide(color: glass.border)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: onSurface,
        backgroundColor: fieldFill,
        minimumSize: const Size(64, 50),
        padding: buttonPadding,
        textStyle: buttonText,
        side: BorderSide(color: separator),
        shape: sq(Radii.md),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: accent,
        textStyle: buttonText,
        minimumSize: const Size(48, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: sq(Radii.sm),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(shape: sq(Radii.sm)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: accent,
      foregroundColor: onAccent,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: sq(Radii.lg),
      extendedTextStyle: buttonText,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: fieldFill,
        selectedBackgroundColor: accent.withValues(alpha: 0.18),
        selectedForegroundColor: onSurface,
        side: BorderSide(color: separator),
        textStyle: text.labelMedium,
        shape: sq(Radii.sm),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: text.bodyLarge!.copyWith(color: secondary.withValues(alpha: 0.8)),
      labelStyle: text.bodyMedium!.copyWith(color: secondary),
      floatingLabelStyle: text.bodyMedium!.copyWith(color: accent, fontWeight: FontWeight.w600),
      prefixIconColor: secondary,
      suffixIconColor: secondary,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        borderSide: BorderSide(color: separator),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        borderSide: BorderSide(color: accent, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        borderSide: BorderSide(color: scheme.error),
      ),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: fieldFill,
      selectedColor: accent.withValues(alpha: 0.18),
      side: BorderSide(color: separator),
      labelStyle: text.labelMedium,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: sq(Radii.sm),
    ),
    listTileTheme: ListTileThemeData(
      tileColor: Colors.transparent,
      iconColor: secondary,
      titleTextStyle: text.bodyLarge!.copyWith(fontSize: 15, fontWeight: FontWeight.w500),
      subtitleTextStyle: text.bodySmall!.copyWith(fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: Gaps.md, vertical: 2),
      shape: sq(Radii.md),
      minVerticalPadding: 10,
    ),
    expansionTileTheme: ExpansionTileThemeData(
      backgroundColor: Colors.transparent,
      collapsedBackgroundColor: Colors.transparent,
      iconColor: accent,
      collapsedIconColor: secondary,
      shape: sq(Radii.md),
      collapsedShape: sq(Radii.md),
      expansionAnimationStyle: AnimationStyle(curve: Motion.spring, duration: Motion.medium),
    ),
    dividerTheme: DividerThemeData(color: separator, thickness: 0.6, space: 1),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark ? const Color(0xFF2A2A30) : const Color(0xFF1C1C1E),
      contentTextStyle: text.bodyMedium!.copyWith(color: Colors.white),
      actionTextColor: accent,
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(Gaps.md, 0, Gaps.md, 96),
      shape: sq(Radii.md),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: isDark ? const Color(0xFF222227) : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: glass.shadow,
      textStyle: text.bodyMedium!.copyWith(color: onSurface),
      shape: sq(Radii.md, BorderSide(color: glass.border)),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        shape: WidgetStatePropertyAll(sq(Radii.md)),
        backgroundColor: WidgetStatePropertyAll(isDark ? const Color(0xFF222227) : Colors.white),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: ShapeDecoration(
        color: isDark ? const Color(0xFF3A3A40) : const Color(0xFF2C2C2E),
        shape: sq(Radii.xs),
      ),
      textStyle: text.labelSmall!.copyWith(color: Colors.white),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: accent,
      linearTrackColor: onSurface.withValues(alpha: 0.08),
      circularTrackColor: Colors.transparent,
      linearMinHeight: 8,
      borderRadius: BorderRadius.circular(Radii.pill),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? const Color(0xFF34C759)
            : onSurface.withValues(alpha: 0.16),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: BorderSide(color: secondary, width: 1.4),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: onSurface,
      unselectedLabelColor: secondary,
      labelStyle: text.labelLarge,
      unselectedLabelStyle: text.labelLarge!.copyWith(fontWeight: FontWeight.w500),
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: Colors.transparent,
      indicator: ShapeDecoration(
        color: accent.withValues(alpha: 0.16),
        shape: sq(Radii.sm),
      ),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: sq(Radii.xxl),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: surface,
      shape: sq(Radii.xxl),
      hourMinuteShape: sq(Radii.md),
      dayPeriodShape: sq(Radii.sm),
    ),
    badgeTheme: BadgeThemeData(backgroundColor: accent, textColor: onAccent),
  );
}

/// Escala tipográfica inspirada no iOS, Inter com tracking-tight.
TextTheme _textTheme(Color onSurface, Color secondary) {
  TextStyle s(double size, FontWeight w, double tracking, {Color? color, double? height}) =>
      TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: w,
        letterSpacing: tracking,
        height: height,
        color: color ?? onSurface,
      );

  return TextTheme(
    displayLarge: s(48, FontWeight.w700, -1.4, height: 1.05),
    displayMedium: s(40, FontWeight.w700, -1.1, height: 1.08),
    displaySmall: s(34, FontWeight.w700, -0.9, height: 1.1),
    headlineLarge: s(30, FontWeight.w700, -0.8, height: 1.15),
    headlineMedium: s(26, FontWeight.w700, -0.6, height: 1.18),
    headlineSmall: s(22, FontWeight.w600, -0.45, height: 1.2),
    titleLarge: s(20, FontWeight.w600, -0.35, height: 1.25),
    titleMedium: s(17, FontWeight.w600, -0.25, height: 1.3),
    titleSmall: s(15, FontWeight.w600, -0.15, height: 1.3),
    bodyLarge: s(16, FontWeight.w400, -0.2, height: 1.4),
    bodyMedium: s(14, FontWeight.w400, -0.1, height: 1.4, color: secondary),
    bodySmall: s(12.5, FontWeight.w400, -0.05, height: 1.35, color: secondary),
    labelLarge: s(15, FontWeight.w600, -0.15),
    labelMedium: s(13, FontWeight.w500, -0.05),
    labelSmall: s(11, FontWeight.w500, 0.05),
  );
}
