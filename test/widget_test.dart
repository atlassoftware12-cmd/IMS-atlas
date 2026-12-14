import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    await resetDependencies();
    SharedPreferences.setMockInitialValues({});
    final dbService = DatabaseService(
      databaseFactory: databaseFactoryFfiNoIsolate,
      databasePathOverride: inMemoryDatabasePath,
    );
    await configureDependencies(
      databaseServiceOverride: dbService,
      enforceLicence: false,
    );
  });

  tearDown(() async {
    if (sl.isRegistered<DatabaseService>()) {
      await sl<DatabaseService>().close();
    }
    await resetDependencies();
  });

  testWidgets('AtlasImsApp renders Dashboard KPIs and navigates to Settings', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AtlasImsApp());
    await tester.pumpAndSettle();

    expect(find.text("Today's sales"), findsOneWidget);
    expect(find.text('New sale'), findsOneWidget);

    // Open drawer on default test viewport (800x600 is < 840) and open Settings.
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Store details'), findsOneWidget);
    expect(find.byType(SegmentedButton<ThemeMode>), findsOneWidget);
  });

  testWidgets('POS page renders on compact mobile viewport without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AtlasImsApp());
    await tester.pumpAndSettle();

    // Verify Dashboard renders cleanly on 360x640 (including Stock Alerts & Recent Sales headers)
    await tester.scrollUntilVisible(
      find.text('Stock alerts'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Stock alerts'), findsOneWidget);
    await tester.pumpAndSettle();

    // Navigate to POS tab on mobile NavigationBar
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('POS'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Point of Sale'), findsOneWidget);

    // Open camera preview panel on compact 360x640 screen -> must not overflow
    await tester.tap(find.byTooltip('Scan with camera'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close camera'), findsOneWidget);

    // Hide camera, open Discount and Tax dialogs and test Cancel + Apply without controller disposal crash
    await tester.tap(find.byTooltip('Close camera'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Discount'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Discount'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '25');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tax 0%'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tax 0%'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '13');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.text('Tax 13%'), findsOneWidget);

    // Re-open camera and simulate software keyboard open -> must not overflow
    await tester.tap(find.byTooltip('Scan with camera'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close camera'), findsOneWidget);
    tester.view.resetViewInsets();

    // Open Add Product from Products tab on 360x640 -> Unit dropdown must not overflow
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Products'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Unit'), findsOneWidget);
    expect(find.text('Opening Stock *'), findsOneWidget);
  });
}
