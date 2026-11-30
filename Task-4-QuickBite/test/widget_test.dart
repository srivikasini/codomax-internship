import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quickbite_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('Food ordering, cart checkout, tracking & diagnostics flow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const QuickBiteApp(attachProfiler: false));
    await tester.pumpAndSettle();

    expect(find.text('QuickBite Dev'), findsOneWidget);
    expect(find.text('Ghee Roast Masala Dosa'), findsOneWidget);

    // Add first dish to cart via customization bottom sheet.
    await tapVisible(tester, find.text('Add').first);
    await tapVisible(tester, find.text('Add to Cart • ₹140'));

    // Wait for SnackBar to dismiss, then open Cart tab.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Cart'));
    expect(find.text('Your Cart'), findsOneWidget);

    // Place order and verify Orders & Tracking screen.
    await tapVisible(tester, find.textContaining('Place Order'));
    expect(find.text('Orders & Tracking'), findsOneWidget);
    expect(find.text('QB-101 • 1 items'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Advance Status'));

    // Open Diagnostics tab and verify hardware/error/profiling cards.
    await tapVisible(tester, find.text('Diagnostics'));
    expect(find.text('Hardware & Profiling'), findsOneWidget);
    expect(find.text('Simulate Error'), findsOneWidget);
    await tapVisible(tester, find.text('Simulate Error'));
    expect(find.text('Global Error Boundary (1)'), findsOneWidget);
  });

  testWidgets(
      'Dynamic menu CRUD, availability, custom location, and custom payment UI flow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const QuickBiteApp(attachProfiler: false));
    await tester.pumpAndSettle();

    // 1. Add a new dish via New Dish dialog.
    await tapVisible(tester, find.text('New Dish'));
    expect(find.text('Add New Menu Item'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Dish Name *'),
      'Mushroom Pepper Fry',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kitchen / Restaurant *'),
      'Chettinad Spice Co',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Price (₹) *'),
      '195',
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Add Dish'));
    expect(find.text('Mushroom Pepper Fry'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // 2. Mark newly added dish Unavailable Today via popup menu.
    await tapVisible(tester, find.byTooltip('Manage menu item').first);
    await tapVisible(tester, find.text('Mark Unavailable Today'));
    expect(find.text('Unavailable Today'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // 3. Delete the newly added dish with confirmation.
    await tapVisible(tester, find.byTooltip('Manage menu item').first);
    await tapVisible(tester, find.text('Delete Dish'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Delete'));
    expect(find.text('Mushroom Pepper Fry'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // 4. Add custom delivery location from Location sheet.
    await tapVisible(tester, find.byIcon(Icons.location_on_outlined).first);
    expect(find.text('Delivery Location'), findsOneWidget);
    await tapVisible(tester, find.text('Add New'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Address Label *'),
      'Study Room',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Street / Landmark *'),
      '42 Anna Salai, Chennai',
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Save Address'));
    expect(find.textContaining('Study Room'), findsWidgets);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // 5. Add dish to cart, open Cart tab, and add a custom payment method.
    await tapVisible(tester, find.text('Add').first);
    await tapVisible(tester, find.text('Add to Cart • ₹140'));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('Cart'));
    await tapVisible(tester, find.text('Add Payment'));
    expect(find.text('Add Payment Method'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Method Name *'),
      'PhonePe Personal',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'UPI ID *'),
      'srivikasini@ybl',
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Save Method'));
    expect(find.text('PhonePe Personal'), findsOneWidget);
    expect(find.text('srivikasini@ybl'), findsOneWidget);
  });
}
