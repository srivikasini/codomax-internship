import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../models/food_models.dart';
import '../state/quickbite_scope.dart';
import '../widgets/veg_badge.dart';

/// Restaurant discovery, live GPS & custom locations, dynamic menu CRUD, and ordering screen.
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

  Future<void> _showAddLocationDialog() async {
    final store = QuickBiteScope.of(context).store;
    final result = await showDialog<({String label, String address})>(
      context: context,
      builder: (_) => _AddLocationDialog(
        gpsCoords: store.selectedLocation.formattedCoords,
      ),
    );

    if (result != null && mounted) {
      await store.addCustomLocation(
        label: result.label,
        addressLine: result.address,
      );
      if (mounted) {
        showQuickBiteSnackBar(
          context,
          message: 'Saved delivery location "${result.label}".',
        );
      }
    }
  }

  Future<void> _showLocationSheet() async {
    final store = QuickBiteScope.of(context).store;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: store,
          builder: (_, _) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Delivery Location',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: QuickBiteTheme.textPrimary,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            _showAddLocationDialog();
                          },
                          icon: const Icon(Icons.add_location_alt_outlined),
                          label: const Text('Add New'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Active: ${store.selectedLocation.label} (${store.selectedLocation.formattedCoords})',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: QuickBiteTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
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
                    const SizedBox(height: 14),
                    const Text(
                      'Saved Addresses',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: QuickBiteTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: store.savedLocations.length,
                        itemBuilder: (context, index) {
                          final loc = store.savedLocations[index];
                          final isSelected =
                              store.selectedLocation.label == loc.label;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: isSelected
                                  ? QuickBiteTheme.primary
                                  : QuickBiteTheme.textSecondary,
                            ),
                            title: Text(
                              loc.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              loc.addressLine.isNotEmpty
                                  ? '${loc.addressLine} • ${loc.formattedCoords}'
                                  : loc.formattedCoords,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: (loc.isCustom &&
                                    store.savedLocations.length > 1)
                                ? IconButton(
                                    tooltip: 'Delete address',
                                    onPressed: () =>
                                        store.deleteSavedLocation(loc.id),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: QuickBiteTheme.danger,
                                    ),
                                  )
                                : null,
                            onTap: () {
                              store.selectLocation(loc);
                              Navigator.of(sheetContext).pop();
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showAddDishDialog() async {
    final result = await showDialog<
        ({
          String name,
          String restaurantName,
          double priceInr,
          FoodCategory category,
          bool isVeg,
          String description,
        })>(
      context: context,
      builder: (_) => const _AddDishDialog(),
    );

    if (result != null && mounted) {
      await QuickBiteScope.of(context).store.addDish(
            name: result.name,
            restaurantName: result.restaurantName,
            priceInr: result.priceInr,
            category: result.category,
            isVeg: result.isVeg,
            description: result.description,
          );
      if (mounted) {
        showQuickBiteSnackBar(
          context,
          message: 'Added "${result.name}" to menu.',
        );
      }
    }
  }

  Future<void> _confirmDeleteDish(MenuDish dish) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Remove Menu Item'),
          content: Text(
            'Remove "${dish.name}" from today\'s menu? You can restore default dishes anytime.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: QuickBiteTheme.danger,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await QuickBiteScope.of(context).store.deleteDish(dish.id);
      if (mounted) {
        showQuickBiteSnackBar(
          context,
          message: 'Removed "${dish.name}" from menu.',
        );
      }
    }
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
            final unitPrice = dish.priceInr +
                (extraTopping ? CartItem.extraToppingPriceInr : 0);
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Menu (${dishes.length} dishes)',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: QuickBiteTheme.textPrimary,
                      ),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _showAddDishDialog,
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('New Dish'),
                  ),
                ],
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
                        'No dishes found.',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              store.setSearchQuery('');
                              store.setCategory(FoodCategory.all);
                              store.toggleVegOnly(false);
                            },
                            child: const Text('Reset Filters'),
                          ),
                          OutlinedButton(
                            onPressed: store.restoreDefaultMenu,
                            child: const Text('Restore Default Menu'),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else
                ...dishes.map((dish) {
                  final available = dish.isAvailable;
                  return Opacity(
                    opacity: available ? 1.0 : 0.62,
                    child: Container(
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
                                    PopupMenuButton<String>(
                                      tooltip: 'Manage menu item',
                                      padding: EdgeInsets.zero,
                                      onSelected: (action) {
                                        if (action == 'toggle') {
                                          store.toggleDishAvailability(dish.id);
                                        } else if (action == 'delete') {
                                          _confirmDeleteDish(dish);
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        PopupMenuItem(
                                          value: 'toggle',
                                          child: Text(
                                            available
                                                ? 'Mark Unavailable Today'
                                                : 'Mark Available Today',
                                          ),
                                        ),
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Text(
                                            'Delete Dish',
                                            style: TextStyle(
                                              color: QuickBiteTheme.danger,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        dish.restaurantName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: QuickBiteTheme.primary,
                                        ),
                                      ),
                                    ),
                                    if (!available) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: QuickBiteTheme.danger
                                              .withValues(alpha: 0.1),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: const Text(
                                          'Unavailable Today',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: QuickBiteTheme.danger,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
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
                                      onPressed: available
                                          ? () => _showDishAddSheet(dish)
                                          : null,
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

class _AddLocationDialog extends StatefulWidget {
  const _AddLocationDialog({required this.gpsCoords});

  final String gpsCoords;

  @override
  State<_AddLocationDialog> createState() => _AddLocationDialogState();
}

class _AddLocationDialogState extends State<_AddLocationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _labelCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  @override
  void dispose() {
    _labelCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Add Delivery Location'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _labelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Address Label *',
                  hintText: 'e.g., Home — Adyar, Office — OMR',
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Enter a location label.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Street / Landmark *',
                  hintText: 'e.g., 14 Gandhi Nagar, Near Metro Station',
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Enter street or landmark details.'
                    : null,
              ),
              const SizedBox(height: 10),
              Text(
                'GPS Anchor: ${widget.gpsCoords}',
                style: const TextStyle(
                  fontSize: 12,
                  color: QuickBiteTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop((
                label: _labelCtrl.text.trim(),
                address: _addressCtrl.text.trim(),
              ));
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: QuickBiteTheme.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Save Address'),
        ),
      ],
    );
  }
}

class _AddDishDialog extends StatefulWidget {
  const _AddDishDialog();

  @override
  State<_AddDishDialog> createState() => _AddDishDialogState();
}

class _AddDishDialogState extends State<_AddDishDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _kitchenCtrl = TextEditingController(text: 'Chef Special Kitchen');
  final _priceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  var _selectedCat = FoodCategory.southIndian;
  var _isVeg = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _kitchenCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Add New Menu Item'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Dish Name *',
                    hintText: 'e.g., Paneer Butter Masala Bowl',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter dish name.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _kitchenCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Kitchen / Restaurant *',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter kitchen name.'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Price (₹) *',
                          prefixText: '₹ ',
                        ),
                        validator: (v) {
                          final parsed = double.tryParse(v ?? '');
                          if (parsed == null || parsed <= 0) {
                            return 'Valid ₹ price';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<FoodCategory>(
                        initialValue: _selectedCat,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        items: FoodCategory.selectable
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(
                                  c.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedCat = val);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      label: Text('Pure Veg'),
                      icon: Icon(Icons.eco_outlined, size: 16),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text('Non-Veg'),
                      icon: Icon(Icons.set_meal_outlined, size: 16),
                    ),
                  ],
                  selected: {_isVeg},
                  showSelectedIcon: false,
                  onSelectionChanged: (sel) {
                    setState(() => _isVeg = sel.first);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    hintText: 'Fresh ingredients, serving size...',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop((
                name: _nameCtrl.text.trim(),
                restaurantName: _kitchenCtrl.text.trim(),
                priceInr: double.tryParse(_priceCtrl.text.trim()) ?? 120,
                category: _selectedCat,
                isVeg: _isVeg,
                description: _descCtrl.text.trim(),
              ));
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: QuickBiteTheme.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Add Dish'),
        ),
      ],
    );
  }
}
