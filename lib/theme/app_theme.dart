import 'package:flutter/material.dart';
import 'tokens.dart';

ThemeData buildAppTheme() {
  const scheme = ColorScheme.light(
    primary: AppColors.ink,
    onPrimary: AppColors.panel,
    secondary: AppColors.work,
    onSecondary: AppColors.ink,
    surface: AppColors.panel,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkSoft,
    outline: AppColors.line,
    outlineVariant: AppColors.line,
    error: AppColors.absent,
    onError: AppColors.ink,
    surfaceTint: Colors.transparent,
  );
  const panelShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppSizes.panelRadius)),
    side: BorderSide(color: AppColors.line),
  );
  Color? selectedFill(Set<WidgetState> states) =>
      states.contains(WidgetState.selected) ? AppColors.work : null;
  Color? selectedText(Set<WidgetState> states) =>
      states.contains(WidgetState.disabled) ? AppColors.line : AppColors.ink;

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'IBMPlexSansKR',
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.panel,
      elevation: 0,
      shape: panelShape,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.panel,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.panelRadius)),
        side: BorderSide(color: AppColors.line),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      elevation: 0,
      contentTextStyle: AppText.body.copyWith(color: AppColors.panel),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppSizes.controlRadius)),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => selectedFill(s) ?? AppColors.panel),
      checkColor: const WidgetStatePropertyAll(AppColors.ink),
      side: const BorderSide(color: AppColors.ink, width: AppSizes.strongLine),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(4))),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppColors.panel,
      elevation: 0,
      shape: panelShape,
      dayBackgroundColor: WidgetStateProperty.resolveWith(selectedFill),
      dayForegroundColor: WidgetStateProperty.resolveWith(selectedText),
      todayBackgroundColor: WidgetStateProperty.resolveWith(selectedFill),
      todayForegroundColor: const WidgetStatePropertyAll(AppColors.ink),
      todayBorder: const BorderSide(color: AppColors.ink, width: AppSizes.strongLine),
      yearBackgroundColor: WidgetStateProperty.resolveWith(selectedFill),
      yearForegroundColor: WidgetStateProperty.resolveWith(selectedText),
    ),
  );
}
