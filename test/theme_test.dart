// The apps that still use the deprecated library are supported.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pending_button/pending_button.dart';

const _lightPrimary = Color(0xFFFF0000);
const _lightOnPrimary = Color(0xFF00FF00);
const _darkPrimary = Color(0xFF0000FF);
const _darkOnPrimary = Color(0xFFFFFF00);
const _error = Color(0xFF123456);
const _fontSize = 17.0;

Widget _legacyApp(Widget child, {required bool dark}) => legacy.MaterialApp(
  themeMode: dark ? legacy.ThemeMode.dark : legacy.ThemeMode.light,
  theme: legacy.ThemeData(
    colorScheme: const legacy.ColorScheme.light(
      primary: _lightPrimary,
      onPrimary: _lightOnPrimary,
      error: _error,
    ),
    textTheme: const legacy.TextTheme(
      bodyMedium: TextStyle(fontSize: _fontSize),
    ),
  ),
  darkTheme: legacy.ThemeData(
    colorScheme: const legacy.ColorScheme.dark(
      primary: _darkPrimary,
      onPrimary: _darkOnPrimary,
      error: _error,
    ),
    textTheme: const legacy.TextTheme(
      bodyMedium: TextStyle(fontSize: _fontSize),
    ),
  ),
  home: legacy.Scaffold(body: Center(child: child)),
);

Widget _materialUiApp(Widget child, {required bool dark}) => MaterialApp(
  themeMode: dark ? ThemeMode.dark : ThemeMode.light,
  theme: ThemeData(
    colorScheme: const ColorScheme.light(
      primary: _lightPrimary,
      onPrimary: _lightOnPrimary,
      error: _error,
    ),
    textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: _fontSize)),
  ),
  darkTheme: ThemeData(
    colorScheme: const ColorScheme.dark(
      primary: _darkPrimary,
      onPrimary: _darkOnPrimary,
      error: _error,
    ),
    textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: _fontSize)),
  ),
  home: Scaffold(body: Center(child: child)),
);

Future<void> _pump(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  // The theme change is animated.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

TextStyle _textStyle(WidgetTester tester, String text) =>
    DefaultTextStyle.of(tester.element(find.text(text))).style;

Color? _iconColor(WidgetTester tester) => tester
    .widget<RichText>(
      find.descendant(
        of: find.byIcon(Icons.add),
        matching: find.byType(RichText),
      ),
    )
    .text
    .style!
    .color;

BoxDecoration _decoration(WidgetTester tester) =>
    tester.widget<Ink>(find.byType(Ink).first).decoration! as BoxDecoration;

void _expectColors(WidgetTester tester, {required bool dark}) {
  final primary = dark ? _darkPrimary : _lightPrimary;
  expect(_decoration(tester).color, primary);
  expect(
    _textStyle(tester, 'filled').color,
    dark ? _darkOnPrimary : _lightOnPrimary,
  );
  expect(_textStyle(tester, 'filled').fontSize, _fontSize);
  expect(_textStyle(tester, 'outlined').color, primary);
  expect(_textStyle(tester, 'text').color, primary);
  expect(_iconColor(tester), primary);
}

void main() {
  final buttons = Column(
    children: [
      PendingButton(asynFunction: () {}, child: const Text('filled')),
      PendingButton.outlined(
        asynFunction: () {},
        child: const Text('outlined'),
      ),
      PendingButton.text(asynFunction: () {}, child: const Text('text')),
      PendingButton.icon(asynFunction: () {}, child: const Icon(Icons.add)),
    ],
  );

  for (final (name, app) in [
    ('flutter/material.dart', _legacyApp),
    ('material_ui', _materialUiApp),
  ]) {
    group('in an app using $name', () {
      for (final dark in [false, true]) {
        testWidgets('uses the ${dark ? 'dark' : 'light'} theme', (
          tester,
        ) async {
          await _pump(tester, app(buttons, dark: dark));
          _expectColors(tester, dark: dark);
        });
      }

      testWidgets('follows a theme switch', (tester) async {
        for (final dark in [false, true, false]) {
          await _pump(tester, app(buttons, dark: dark));
          _expectColors(tester, dark: dark);
        }
      });

      testWidgets('shows the error color of the theme', (tester) async {
        final button = PendingButton(
          asynFunction: () async => throw Exception('failed'),
          child: const Text('filled'),
        );
        await _pump(tester, app(button, dark: false));
        await tester.tap(find.text('filled'));
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(_decoration(tester).color, _error);
        await tester.pump(const Duration(seconds: 1));
      });

      testWidgets('gives priority to the theme parameter', (tester) async {
        const color = Color(0xFF654321);
        final button = PendingButton(
          asynFunction: () {},
          theme: ThemeData(
            colorScheme: const ColorScheme.light(primary: color),
          ),
          child: const Text('filled'),
        );
        await _pump(tester, app(button, dark: true));
        expect(_decoration(tester).color, color);
      });
    });
  }

  testWidgets('prefers a material_ui theme inside an older app', (
    tester,
  ) async {
    const color = Color(0xFF654321);
    final button = Theme(
      data: ThemeData(colorScheme: const ColorScheme.light(primary: color)),
      child: PendingButton(asynFunction: () {}, child: const Text('filled')),
    );
    await _pump(tester, _legacyApp(button, dark: false));
    expect(_decoration(tester).color, color);
  });

  group('PendingButton.icon', () {
    const color = Color(0xFF654321);

    testWidgets('uses iconColor', (tester) async {
      final button = PendingButton.icon(
        asynFunction: () {},
        iconColor: color,
        child: const Icon(Icons.add),
      );
      await _pump(tester, _materialUiApp(button, dark: false));
      expect(_iconColor(tester), color);
    });

    testWidgets('keeps the color set on the Icon', (tester) async {
      final button = PendingButton.icon(
        asynFunction: () {},
        iconColor: _error,
        child: const Icon(Icons.add, color: color),
      );
      await _pump(tester, _materialUiApp(button, dark: false));
      expect(_iconColor(tester), color);
    });
  });
}
