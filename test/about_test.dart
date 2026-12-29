import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:retro_phone/about/about_screen.dart';
import 'package:retro_phone/about/app_info.dart';
import 'package:retro_phone/theme/lcd_theme.dart';

import 'support/fakes.dart';

Future<void> _flush(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

void main() {
  test('app info name and version match the project', () {
    expect(AppInfo.name, 'RetroPhone');
    expect(AppInfo.fontLicenceAsset, 'assets/fonts/OFL.txt');
    expect(File(AppInfo.fontLicenceAsset).existsSync(), isTrue);

    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*([^\s#]+)',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(match, isNotNull);
    expect(AppInfo.version, match!.group(1)!.split('+').first);
  });

  testWidgets('AssetFontLicenceSource loads the bundled OFL text', (
    tester,
  ) async {
    final text = await tester.runAsync(
      () => const AssetFontLicenceSource().load(),
    );

    expect(text, isNotNull);
    expect(text, contains('Copyright 2001 The Silkscreen Project Authors'));
    expect(text, contains('SIL OPEN FONT LICENSE Version 1.1'));
    expect(text, contains('Permission is hereby granted, free of charge'));
    expect(text, File(AppInfo.fontLicenceAsset).readAsStringSync());
  });

  testWidgets('AboutScreen shows name and version while licence loads', (
    tester,
  ) async {
    final source = FakeFontLicenceSource(hold: true);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLcdTheme(),
        home: Scaffold(body: AboutScreen(licenceSource: source)),
      ),
    );

    expect(find.text('RetroPhone'), findsOneWidget);
    expect(find.text('1.0.0'), findsOneWidget);
    expect(find.byKey(AboutScreen.loadingKey), findsOneWidget);
    expect(find.text('LOADING'), findsOneWidget);
    expect(source.loadCount, 1);

    source.licence = 'SIL OPEN FONT LICENSE Version 1.1\nFull licence text.';
    source.completeNextLoad();
    await _flush(tester);

    expect(find.byKey(AboutScreen.loadingKey), findsNothing);
    expect(find.byKey(AboutScreen.errorKey), findsNothing);
    expect(find.byKey(AboutScreen.licenceKey), findsOneWidget);
    expect(
      find.text('SIL OPEN FONT LICENSE Version 1.1\nFull licence text.'),
      findsOneWidget,
    );
    final licenceText = tester.widget<Text>(find.byKey(AboutScreen.licenceKey));
    expect(licenceText.style?.fontFamily, LcdTypography.pixelFontFamily);
    expect(licenceText.style?.color, LcdPalette.ink);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AboutScreen shows a message when the licence fails to load', (
    tester,
  ) async {
    final source = FakeFontLicenceSource(
      error: StateError('missing font licence'),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLcdTheme(),
        home: Scaffold(body: AboutScreen(licenceSource: source)),
      ),
    );
    await _flush(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('RetroPhone'), findsOneWidget);
    expect(find.text('1.0.0'), findsOneWidget);
    expect(find.byKey(AboutScreen.loadingKey), findsNothing);
    expect(find.byKey(AboutScreen.licenceKey), findsNothing);
    expect(find.byKey(AboutScreen.errorKey), findsOneWidget);
    expect(find.text('FONT LICENCE UNAVAILABLE'), findsOneWidget);
  });

  testWidgets('AboutScreen keeps a long licence in a scrollable area', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 480);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final longLicence = List<String>.generate(
      80,
      (index) => 'Licence line ${index + 1}: ${'text ' * 12}',
    ).join('\n');
    final source = FakeFontLicenceSource(licence: longLicence);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLcdTheme(),
        home: Scaffold(body: AboutScreen(licenceSource: source)),
      ),
    );
    await _flush(tester);

    expect(tester.takeException(), isNull);
    final scrollableFinder = find.descendant(
      of: find.byKey(AboutScreen.scrollKey),
      matching: find.byType(Scrollable),
    );
    expect(scrollableFinder, findsOneWidget);
    final position = tester.state<ScrollableState>(scrollableFinder).position;
    expect(position.maxScrollExtent, greaterThan(0));
    expect(position.pixels, 0);

    await tester.drag(find.byKey(AboutScreen.scrollKey), const Offset(0, -220));
    await tester.pump();

    expect(position.pixels, greaterThan(0));
    expect(find.byKey(AboutScreen.licenceKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
