import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../state/quickbite_scope.dart';
import 'cart_screen.dart';
import 'diagnostics_screen.dart';
import 'home_screen.dart';
import 'orders_screen.dart';

/// Responsive 4-tab navigation shell for QuickBite.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  Widget _buildTab() {
    switch (_selectedIndex) {
      case 0:
        return HomeScreen(
          onOpenCart: () => setState(() => _selectedIndex = 1),
        );
      case 1:
        return CartScreen(
          onOrderPlaced: () => setState(() => _selectedIndex = 2),
        );
      case 2:
        return const OrdersScreen();
      case 3:
      default:
        return const DiagnosticsScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    final store = QuickBiteScope.of(context).store;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final cartBadge = store.cartCount;
        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                if (isWide)
                  NavigationRail(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: (idx) {
                      setState(() => _selectedIndex = idx);
                    },
                    extended: MediaQuery.sizeOf(context).width >= 1100,
                    backgroundColor: QuickBiteTheme.surface,
                    indicatorColor:
                        QuickBiteTheme.primary.withValues(alpha: 0.14),
                    destinations: [
                      const NavigationRailDestination(
                        icon: Icon(Icons.restaurant_menu_outlined),
                        selectedIcon: Icon(
                          Icons.restaurant_menu,
                          color: QuickBiteTheme.primary,
                        ),
                        label: Text('Menu'),
                      ),
                      NavigationRailDestination(
                        icon: Badge(
                          isLabelVisible: cartBadge > 0,
                          label: Text('$cartBadge'),
                          child: const Icon(Icons.shopping_bag_outlined),
                        ),
                        selectedIcon: Badge(
                          isLabelVisible: cartBadge > 0,
                          label: Text('$cartBadge'),
                          child: const Icon(
                            Icons.shopping_bag,
                            color: QuickBiteTheme.primary,
                          ),
                        ),
                        label: const Text('Cart'),
                      ),
                      const NavigationRailDestination(
                        icon: Icon(Icons.delivery_dining_outlined),
                        selectedIcon: Icon(
                          Icons.delivery_dining,
                          color: QuickBiteTheme.primary,
                        ),
                        label: Text('Orders'),
                      ),
                      const NavigationRailDestination(
                        icon: Icon(Icons.speed_outlined),
                        selectedIcon: Icon(
                          Icons.speed,
                          color: QuickBiteTheme.primary,
                        ),
                        label: Text('Diagnostics'),
                      ),
                    ],
                  ),
                if (isWide)
                  const VerticalDivider(
                    width: 1,
                    color: QuickBiteTheme.border,
                  ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: _buildTab(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (idx) {
                    setState(() => _selectedIndex = idx);
                  },
                  destinations: [
                    const NavigationDestination(
                      icon: Icon(Icons.restaurant_menu_outlined),
                      selectedIcon: Icon(Icons.restaurant_menu),
                      label: 'Menu',
                    ),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: cartBadge > 0,
                        label: Text('$cartBadge'),
                        child: const Icon(Icons.shopping_bag_outlined),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: cartBadge > 0,
                        label: Text('$cartBadge'),
                        child: const Icon(Icons.shopping_bag),
                      ),
                      label: 'Cart',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.delivery_dining_outlined),
                      selectedIcon: Icon(Icons.delivery_dining),
                      label: 'Orders',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.speed_outlined),
                      selectedIcon: Icon(Icons.speed),
                      label: 'Diagnostics',
                    ),
                  ],
                ),
        );
      },
    );
  }
}
