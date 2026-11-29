import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../models/food_models.dart';
import '../state/quickbite_scope.dart';
import '../widgets/veg_badge.dart';

/// Restaurant discovery, live GPS location bar, category filters, and menu ordering screen.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenCart,
  });

  final VoidCallback onOpenCart;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showLocationSheet() async {
    final store = QuickBiteScope.of(context).store;
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Delivery Location',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: QuickBiteTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Current: ${store.selectedLocation.label} (${store.selectedLocation.formattedCoords})',
                style: const TextStyle(
                  fontSize: 13,
                  color: QuickBiteTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    final err = await store.detectLiveGpsLocation();
                    if (!mounted) return;
                    showQuickBiteSnackBar(
                      context,
                      message: err ??
                          'GPS updated: ${store.selectedLocation.formattedCoords}',
                      isError: err != null,
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: QuickBiteTheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.my_location),
                  label: const Text('Detect Live GPS Coordinates'),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Or choose a saved zone:',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: QuickBiteTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Anna Nagar, Chennai'),
                    onPressed: () {
                      store.selectPresetLocation(
                        label: 'Anna Nagar, Chennai',
                        lat: 13.0850,
                        lng: 80.2101,
                      );
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                  ActionChip(
                    label: const Text('Indiranagar, Bengaluru'),
                    onPressed: () {
                      store.selectPresetLocation(
                        label: 'Indiranagar, Bengaluru',
                        lat: 12.9784,
                        lng: 77.6408,
                      );
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                  ActionChip(
                    label: const Text('Bandra West, Mumbai'),
                    onPressed: () {
                      store.selectPresetLocation(
                        label: 'Bandra West, Mumbai',
                        lat: 19.0596,
                        lng: 72.8295,
                      );
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showDishAddSheet(MenuDish dish) async {
    var extraTopping = false;
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final unitPrice =
                dish.priceInr + (extraTopping ? CartItem.extraToppingPriceInr : 0);
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      VegIndicator(isVeg: dish.isVeg),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          dish.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: QuickBiteTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    dish.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: QuickBiteTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  CheckboxListTile(
                    value: extraTopping,
                    activeColor: QuickBiteTheme.primary,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Add Extra Cheese / Ghee Dip'),
                    subtitle: Text(
                      '+₹${CartItem.extraToppingPriceInr.round()}',
                      style: const TextStyle(color: QuickBiteTheme.primary),
                    ),
                    onChanged: (val) {
                      setModalState(() {
                        extraTopping = val ?? false;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        QuickBiteScope.of(context).store.addToCart(
                              dish,
                              extraTopping: extraTopping,
                            );
                        Navigator.of(sheetContext).pop();
                        showQuickBiteSnackBar(
                          context,
                          message: '${dish.name} added to cart.',
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: QuickBiteTheme.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: Text('Add to Cart • ₹${unitPrice.round()}'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = QuickBiteScope.of(context).store;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final dishes = store.filteredDishes;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          QuickBiteTheme.primary,
                          QuickBiteTheme.primaryDark,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.fastfood_outlined,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: _showLocationSheet,
                      borderRadius: BorderRadius.circular(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  store.config.appName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: QuickBiteTheme.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: QuickBiteTheme.primary
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  store.config.environment.name.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: QuickBiteTheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: QuickBiteTheme.primary,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  store.isDetectingLocation
                                      ? 'Acquiring GPS coordinates...'
                                      : '${store.selectedLocation.label} (${store.selectedLocation.formattedCoords})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: QuickBiteTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Open Cart',
                    onPressed: widget.onOpenCart,
                    icon: Badge(
                      isLabelVisible: store.cartCount > 0,
                      label: Text('${store.cartCount}'),
                      child: const Icon(Icons.shopping_bag_outlined),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchController,
                onChanged: store.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Search dosa, biryani, pizza, coffee...',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: QuickBiteTheme.textSecondary,
                  ),
                  suffixIcon: store.searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            store.setSearchQuery('');
                          },
                          icon: const Icon(Icons.close),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: FoodCategory.values.map((cat) {
                          final selected = store.selectedCategory == cat;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(cat.label),
                              selected: selected,
                              showCheckmark: false,
                              selectedColor: QuickBiteTheme.primary,
                              backgroundColor: QuickBiteTheme.surface,
                              labelStyle: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : QuickBiteTheme.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) => store.setCategory(cat),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Veg'),
                    selected: store.vegOnly,
                    selectedColor:
                        QuickBiteTheme.vegGreen.withValues(alpha: 0.16),
                    checkmarkColor: QuickBiteTheme.vegGreen,
                    onSelected: store.toggleVegOnly,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Featured Kitchens',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: QuickBiteTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 122,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: store.restaurants.length,
                  itemBuilder: (context, index) {
                    final restaurant = store.restaurants[index];
                    final isFav = store.favoriteIds.contains(restaurant.id);
                    return Container(
                      width: 245,
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: QuickBiteTheme.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: QuickBiteTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: restaurant.accentColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  restaurant.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: QuickBiteTheme.textPrimary,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () =>
                                    store.toggleFavorite(restaurant.id),
                                child: Icon(
                                  isFav
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  size: 18,
                                  color: isFav
                                      ? QuickBiteTheme.danger
                                      : QuickBiteTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            restaurant.cuisine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: QuickBiteTheme.textSecondary,
                            ),
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              const Icon(
                                Icons.star,
                                size: 15,
                                color: QuickBiteTheme.accent,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${restaurant.rating}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  ' • ${restaurant.deliveryMinutes} mins • ${restaurant.distanceKm} km',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: QuickBiteTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Menu (${dishes.length} dishes)',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: QuickBiteTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              if (dishes.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: QuickBiteTheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: QuickBiteTheme.border),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'No dishes match your filters.',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () {
                          _searchController.clear();
                          store.setSearchQuery('');
                          store.setCategory(FoodCategory.all);
                          store.toggleVegOnly(false);
                        },
                        child: const Text('Reset Filters'),
                      ),
                    ],
                  ),
                )
              else
                ...dishes.map((dish) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: QuickBiteTheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: QuickBiteTheme.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: QuickBiteTheme.primary
                                .withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            dish.icon,
                            color: QuickBiteTheme.primary,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  VegIndicator(isVeg: dish.isVeg),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      dish.name,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: QuickBiteTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                dish.restaurantName,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: QuickBiteTheme.primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                dish.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: QuickBiteTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Text(
                                    '₹${dish.priceInr.round()}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: QuickBiteTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      '★ ${dish.rating} • ${dish.prepMinutes}m',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: QuickBiteTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  FilledButton.tonalIcon(
                                    onPressed: () => _showDishAddSheet(dish),
                                    icon: const Icon(Icons.add, size: 16),
                                    label: const Text('Add'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}
