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
}
