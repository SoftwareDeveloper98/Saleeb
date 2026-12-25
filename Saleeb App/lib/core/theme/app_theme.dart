import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_look.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';

abstract final class AppTheme {
  static ThemeData get light => lightFor(ThemeShape.classic);

  static ThemeData get dark => darkFor(ThemeShape.classic);

  /// The light theme with the shape tokens of a season theme.
  ///
  /// Built inside a palette scope so the light and dark themes always get
  /// their own (light / dark-adjusted) palette even when they are created
  /// back-to-back while the app is in dark mode.
  static ThemeData lightFor(ThemeShape shape, {String? headerImage}) =>
      AppColors.withPalette(
        AppColors.basePalette,
        dark: false,
        build: () => _build(dark: false, shape: shape, headerImage: headerImage),
      );

  /// The dark theme with the shape tokens of a season theme.
  static ThemeData darkFor(ThemeShape shape, {String? headerImage}) =>
      AppColors.withPalette(
        AppColors.basePalette,
        dark: true,
        build: () => _build(dark: true, shape: shape, headerImage: headerImage),
      );

  static ThemeData _build({required bool dark, ThemeShape shape = ThemeShape.classic, String? headerImage}) {
    final look = SaleebLook.ofPalette(dark: dark, shape: shape).copyWith(headerImage: headerImage);
    final seeded = ColorScheme.fromSeed(
      seedColor: AppColors.wine,
      brightness: dark ? Brightness.dark : Brightness.light,
    );
    final scheme = seeded.copyWith(
      primary: AppColors.wine,
      onPrimary: AppColors.onWine,
      secondary: AppColors.gold,
      onSecondary: AppColors.onAccent,
      tertiary: AppColors.purple,
      onTertiary: AppColors.white,
      surface: AppColors.ivory,
      onSurface: AppColors.textDark,
      error: AppColors.danger,
      onError: AppColors.white,
    );
    final outline = AppColors.wine.withValues(alpha: dark ? 0.30 : 0.2);
    final subtleOutline = AppColors.wine.withValues(alpha: dark ? 0.22 : 0.12);
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.control),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      extensions: [
        look,
        SaleebPalette(palette: AppColors.palette, isDark: dark),
      ],
      scaffoldBackgroundColor: AppColors.cream,
      canvasColor: AppColors.cream,
      textTheme: AppTextTheme.light,
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: AppText.h2,
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shadowColor: dark
            ? AppColors.black.withValues(alpha: 0.35)
            : AppColors.wine.withValues(alpha: 0.08),
        elevation: AppElevation.flat,
        margin: const EdgeInsets.all(AppSpace.xs),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(look.cardRadius),
          side: BorderSide(color: look.cardBorder),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.wine,
        textColor: AppColors.textDark,
        titleTextStyle: AppText.body.copyWith(fontWeight: FontWeight.w700),
        subtitleTextStyle: AppText.bodyMuted,
        minVerticalPadding: AppSpace.sm,
        minLeadingWidth: 40,
        horizontalTitleGap: AppSpace.md,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.ivory,
        modalBackgroundColor: AppColors.ivory,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.modal,
        modalElevation: AppElevation.modal,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheet),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        showDragHandle: true,
        dragHandleColor: AppColors.wine.withValues(alpha: 0.30),
        dragHandleSize: const Size(40, 4),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: AppColors.ivory,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.modal,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadiusDirectional.horizontal(
            end: Radius.circular(AppRadii.hero),
          ),
        ),
        scrimColor: AppColors.textDark.withValues(alpha: 0.38),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: AppColors.ivory,
        surfaceTintColor: Colors.transparent,
        shadowColor: AppColors.wine.withValues(alpha: 0.08),
        elevation: AppElevation.card,
        indicatorColor: AppColors.wine.withValues(alpha: 0.1),
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.wine
              : AppColors.textMuted,
          size: 22,
        )),
        labelTextStyle: WidgetStateProperty.resolveWith((states) =>
            AppText.caption.copyWith(
              color: states.contains(WidgetState.selected)
                  ? AppColors.wine
                  : AppColors.textMuted,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w800
                  : FontWeight.w600,
            )),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.ivory,
        elevation: AppElevation.flat,
        indicatorColor: AppColors.wine.withValues(alpha: 0.1),
        selectedIconTheme: IconThemeData(color: AppColors.wine),
        unselectedIconTheme: IconThemeData(color: AppColors.textMuted),
        selectedLabelTextStyle: AppText.caption.copyWith(color: AppColors.wine),
        unselectedLabelTextStyle: AppText.caption,
        minWidth: 76,
        minExtendedWidth: 220,
        useIndicator: true,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.ivory,
        elevation: AppElevation.card,
        selectedItemColor: AppColors.wine,
        unselectedItemColor: AppColors.textMuted,
        selectedLabelStyle: AppText.caption.copyWith(fontWeight: FontWeight.w800),
        unselectedLabelStyle: AppText.caption,
        showSelectedLabels: true,
        showUnselectedLabels: false,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.wine,
        unselectedLabelColor: AppColors.textMuted,
        labelStyle: AppText.body.copyWith(fontWeight: FontWeight.w800),
        unselectedLabelStyle: AppText.bodyMuted,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: AppColors.wine, width: 3),
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        dividerColor: AppColors.wine.withValues(alpha: 0.12),
        overlayColor: WidgetStatePropertyAll(AppColors.wine.withValues(alpha: 0.06)),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.wine.withValues(alpha: dark ? 0.20 : 0.10),
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.ivory,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.md,
        ),
        constraints: const BoxConstraints(minHeight: AppSpace.controlHeight),
        errorMaxLines: 3,
        helperMaxLines: 3,
        hintStyle: AppText.bodyMuted,
        labelStyle: AppText.bodyMuted,
        floatingLabelStyle: AppText.body.copyWith(color: AppColors.wine),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: AppColors.wine, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(AppSpace.touchTarget, AppSpace.controlHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl, vertical: AppSpace.md),
          shape: rounded,
          foregroundColor: AppColors.onWine,
          textStyle: AppText.button.copyWith(color: AppColors.onWine),
          animationDuration: const Duration(milliseconds: 180),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(AppSpace.touchTarget, AppSpace.controlHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl, vertical: AppSpace.md),
          shape: rounded,
          foregroundColor: AppColors.onWine,
          textStyle: AppText.button.copyWith(color: AppColors.onWine),
          elevation: 2,
          animationDuration: const Duration(milliseconds: 180),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(AppSpace.touchTarget, AppSpace.touchTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.sm),
          shape: rounded,
          side: BorderSide(color: AppColors.wine.withValues(alpha: 0.6)),
          foregroundColor: AppColors.wine,
          textStyle: AppText.body.copyWith(color: AppColors.wine, fontWeight: FontWeight.w700),
          animationDuration: const Duration(milliseconds: 180),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(AppSpace.touchTarget, AppSpace.touchTarget),
          padding: const EdgeInsets.all(AppSpace.md),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.wine,
          minimumSize: const Size(AppSpace.touchTarget, AppSpace.touchTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.sm),
          shape: rounded,
          textStyle: AppText.body.copyWith(color: AppColors.wine, fontWeight: FontWeight.w700),
          animationDuration: const Duration(milliseconds: 160),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.blush,
        selectedColor: AppColors.wine,
        disabledColor: AppColors.lavender,
        secondarySelectedColor: AppColors.wine,
        labelStyle: AppText.chip,
        secondaryLabelStyle: AppText.chip.copyWith(color: AppColors.onWine),
        shape: const StadiumBorder(),
        side: BorderSide(color: AppColors.wine.withValues(alpha: 0.12)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        showCheckmark: false,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? AppColors.wine : Colors.transparent),
        checkColor: WidgetStatePropertyAll(AppColors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.xs),
        ),
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? AppColors.wine : AppColors.textMuted),
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? AppColors.onWine : AppColors.ivory),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.wine.withValues(alpha: 0.72)
                : AppColors.textMuted.withValues(alpha: 0.24)),
        trackOutlineColor: WidgetStatePropertyAll(subtleOutline),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(AppText.body.copyWith(fontWeight: FontWeight.w700)),
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? AppColors.onWine : AppColors.textDark),
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? AppColors.wine : AppColors.ivory),
          side: WidgetStatePropertyAll(BorderSide(color: subtleOutline)),
          shape: WidgetStatePropertyAll(rounded),
          minimumSize: const WidgetStatePropertyAll(Size(48, AppSpace.touchTarget)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpace.lg)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.wine,
        linearTrackColor: AppColors.lavender,
        circularTrackColor: AppColors.lavender,
        linearMinHeight: 4,
        refreshBackgroundColor: AppColors.ivory,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.wine,
        inactiveTrackColor: AppColors.lavender,
        thumbColor: AppColors.wine,
        overlayColor: AppColors.wine.withValues(alpha: 0.12),
        valueIndicatorColor: AppColors.textDark,
        valueIndicatorTextStyle: AppText.caption.copyWith(color: AppColors.white),
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(AppColors.blush),
        headingTextStyle: AppText.caption.copyWith(color: AppColors.textDark, fontWeight: FontWeight.w800),
        dataTextStyle: AppText.bodyMuted,
        dataRowMinHeight: 52,
        dataRowMaxHeight: 76,
        headingRowHeight: 52,
        horizontalMargin: AppSpace.lg,
        columnSpacing: AppSpace.lg,
        dividerThickness: 0.7,
        decoration: BoxDecoration(
          color: AppColors.ivory,
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: AppColors.wine,
        collapsedIconColor: AppColors.textMuted,
        textColor: AppColors.textDark,
        collapsedTextColor: AppColors.textDark,
        tilePadding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
        childrenPadding: const EdgeInsetsDirectional.fromSTEB(AppSpace.lg, 0, AppSpace.lg, AppSpace.md),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.control)),
        collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.control)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.ivory,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.menu,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          side: BorderSide(color: subtleOutline),
        ),
        textStyle: AppText.body,
        menuPadding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.wine,
        foregroundColor: AppColors.onWine,
        focusColor: AppColors.gold.withValues(alpha: 0.22),
        hoverColor: AppColors.gold.withValues(alpha: 0.16),
        elevation: 4,
        focusElevation: 5,
        hoverElevation: 6,
        highlightElevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.card)),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.wine,
        selectionColor: AppColors.wine.withValues(alpha: 0.2),
        selectionHandleColor: AppColors.wine,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(5),
        radius: const Radius.circular(AppRadii.pill),
        thumbColor: WidgetStatePropertyAll(AppColors.wine.withValues(alpha: 0.35)),
        crossAxisMargin: 2,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.ivory,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.dialog)),
        titleTextStyle: AppText.h2,
        contentTextStyle: AppText.body,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textDark,
        contentTextStyle: AppText.body.copyWith(color: AppColors.white),
        actionTextColor: AppColors.goldLight,
        disabledActionTextColor: AppColors.white.withValues(alpha: 0.54),
        closeIconColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.control)),
        insetPadding: const EdgeInsets.all(AppSpace.lg),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: AppColors.danger,
        textColor: AppColors.white,
        textStyle: AppText.caption.copyWith(color: AppColors.white, fontSize: 10),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
        alignment: AlignmentDirectional.topEnd,
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 450),
        showDuration: const Duration(seconds: 4),
        preferBelow: false,
        decoration: BoxDecoration(
          color: AppColors.textDark,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: AppText.caption.copyWith(color: AppColors.white),
      ),
    );
  }
}
