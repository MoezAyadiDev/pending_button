// Only used to find the theme of the apps that have not migrated yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy show Theme;
import 'package:material_ui/material_ui.dart';

///The values of the application theme used by the button
typedef ButtonThemeValues = ({
  Color primary,
  Color onPrimary,
  Color onTertiary,
  Color error,
  TextStyle textStyle,
});

///Read the `theme` parameter, or the theme of the application
///
///An application that still uses `package:flutter/material.dart` has no
///`material_ui` theme, so its own theme is used
ButtonThemeValues resolveButtonTheme(BuildContext context, ThemeData? theme) {
  if (theme == null &&
      context.findAncestorWidgetOfExactType<Theme>() == null &&
      context.findAncestorWidgetOfExactType<legacy.Theme>() != null) {
    final legacyTheme = legacy.Theme.of(context);
    final colorScheme = legacyTheme.colorScheme;
    return (
      primary: colorScheme.primary,
      onPrimary: colorScheme.onPrimary,
      onTertiary: colorScheme.onTertiary,
      error: colorScheme.error,
      textStyle: legacyTheme.textTheme.bodyMedium!,
    );
  }

  final appTheme = theme ?? Theme.of(context);
  final colorScheme = appTheme.colorScheme;
  return (
    primary: colorScheme.primary,
    onPrimary: colorScheme.onPrimary,
    onTertiary: colorScheme.onTertiary,
    error: colorScheme.error,
    textStyle: appTheme.textTheme.bodyMedium!,
  );
}
