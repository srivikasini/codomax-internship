import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/food_models.dart';
import '../services/error_telemetry_service.dart';
import '../services/hardware_bridge.dart';

/// Action-dispatched state store managing QuickBite menu CRUD, locations, payments, cart & orders.
class QuickBiteStore extends ChangeNotifier {
  QuickBiteStore({
    required this.config,
    required this.errorTelemetry,
    HardwarePlatformAdapter? hardwareAdapter,
    Future<SharedPreferences> Function()? prefsProvider,
  })  : _hardware = hardwareAdapter ?? createHardwareAdapter(),
        _prefsProvider = prefsProvider ?? SharedPreferences.getInstance {
    _notificationPermission = _hardware.notificationPermissionState;
    _dishes.addAll(_defaultDishes());
    _savedLocations.addAll(_defaultLocations());
    _selectedLocation = _savedLocations.first;
    _paymentMethods.addAll(_defaultPaymentMethods());
    _selectedPaymentId = _paymentMethods.first.id;
  }

  static const String _favoritesKey = 'quickbite_favorites_v1';
  static const String _menuKey = 'quickbite_menu_v1';
  static const String _locationsKey = 'quickbite_locations_v1';
  static const String _paymentsKey = 'quickbite_payments_v1';

  final AppConfig config;
  final ErrorTelemetryService errorTelemetry;
  final HardwarePlatformAdapter _hardware;
  final Future<SharedPreferences> Function() _prefsProvider;

  // Catalog & filters
  final List<Restaurant> _restaurants = _defaultRestaurants();
  final List<MenuDish> _dishes = [];
  FoodCategory _selectedCategory = FoodCategory.all;
  bool _vegOnly = false;
  String _searchQuery = '';
  final Set<String> _favoriteIds = {};

  // Cart & checkout state
  final List<CartItem> _cart = [];
  String _couponCode = '';

  // Saved payment methods
  final List<SavedPaymentMethod> _paymentMethods = [];
  late String _selectedPaymentId;

  // Hardware & saved locations
  final List<DeviceLocation> _savedLocations = [];
  late DeviceLocation _selectedLocation;
  bool _isDetectingLocation = false;
  DevicePermissionState _locationPermission = DevicePermissionState.prompt;
  DevicePermissionState _cameraPermission = DevicePermissionState.prompt;
  DevicePermissionState _galleryPermission = DevicePermissionState.prompt;
  late DevicePermissionState _notificationPermission;

  // Orders & middleware action trace
  final List<FoodOrder> _orders = [];
  final List<StoreActionLog> _actionLogs = [];
  int _orderCounter = 100;
  int _idCounter = 0;

  UnmodifiableListView<Restaurant> get restaurants =>
      UnmodifiableListView(_restaurants);
  UnmodifiableListView<MenuDish> get allDishes => UnmodifiableListView(_dishes);
  FoodCategory get selectedCategory => _selectedCategory;
  bool get vegOnly => _vegOnly;
  String get searchQuery => _searchQuery;
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);

  UnmodifiableListView<CartItem> get cart => UnmodifiableListView(_cart);
  String get couponCode => _couponCode;

  UnmodifiableListView<SavedPaymentMethod> get paymentMethods =>
      UnmodifiableListView(_paymentMethods);
  String get selectedPaymentId => _selectedPaymentId;
  SavedPaymentMethod get selectedPaymentMethod {
    return _paymentMethods.firstWhere(
      (m) => m.id == _selectedPaymentId,
      orElse: () => _paymentMethods.first,
    );
  }

  String get paymentMethod => selectedPaymentMethod.displayName;

  UnmodifiableListView<DeviceLocation> get savedLocations =>
      UnmodifiableListView(_savedLocations);
  DeviceLocation get selectedLocation => _selectedLocation;
  bool get isDetectingLocation => _isDetectingLocation;
  DevicePermissionState get locationPermission => _locationPermission;
  DevicePermissionState get cameraPermission => _cameraPermission;
  DevicePermissionState get galleryPermission => _galleryPermission;
  DevicePermissionState get notificationPermission => _notificationPermission;

  UnmodifiableListView<FoodOrder> get orders => UnmodifiableListView(_orders);
  UnmodifiableListView<StoreActionLog> get actionLogs =>
      UnmodifiableListView(_actionLogs);

  int get cartCount => _cart.fold<int>(0, (sum, item) => sum + item.quantity);

  double get cartSubtotalInr =>
      _cart.fold<double>(0.0, (sum, item) => sum + item.lineTotalInr);

  double get cartDiscountInr {
    final sub = cartSubtotalInr;
    if (sub <= 0) return 0.0;
    switch (_couponCode.trim().toUpperCase()) {
      case 'WELCOME50':
        return sub >= 150 ? 50.0 : 0.0;
      case 'QUICK20':
        return math.min(sub * 0.20, 120.0);
      default:
        return 0.0;
    }
  }

  double get cartDeliveryFeeInr {
    if (_cart.isEmpty) return 0.0;
    return cartSubtotalInr >= 499 ? 0.0 : config.deliveryFeeInr;
  }

  double get cartGstInr =>
      math.max(0.0, cartSubtotalInr - cartDiscountInr) * config.gstRate;

  double get cartGrandTotalInr =>
      math.max(0.0, cartSubtotalInr - cartDiscountInr) +
      cartGstInr +
      cartDeliveryFeeInr;

  List<MenuDish> get filteredDishes {
    final q = _searchQuery.trim().toLowerCase();
    return _dishes.where((dish) {
      if (_selectedCategory != FoodCategory.all &&
          dish.category != _selectedCategory) {
        return false;
      }
      if (_vegOnly && !dish.isVeg) return false;
      if (q.isNotEmpty) {
        final inName = dish.name.toLowerCase().contains(q);
        final inRest = dish.restaurantName.toLowerCase().contains(q);
        final inDesc = dish.description.toLowerCase().contains(q);
        if (!inName && !inRest && !inDesc) return false;
      }
      return true;
    }).toList(growable: false);
  }

  Future<void> initialize() async {
    try {
      final prefs = await _prefsProvider();

      final rawFavs = prefs.getString(_favoritesKey);
      if (rawFavs != null && rawFavs.isNotEmpty) {
        final decoded = jsonDecode(rawFavs);
        if (decoded is List) {
          _favoriteIds
            ..clear()
            ..addAll(decoded.whereType<String>());
        }
      }

      final rawMenu = prefs.getString(_menuKey);
      if (rawMenu != null && rawMenu.isNotEmpty) {
        final decoded = jsonDecode(rawMenu);
        if (decoded is List) {
          _dishes
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map>()
                  .map((m) => MenuDish.fromJson(Map<String, dynamic>.from(m))),
            );
        }
      }

      final rawLocations = prefs.getString(_locationsKey);
      if (rawLocations != null && rawLocations.isNotEmpty) {
        final decoded = jsonDecode(rawLocations);
        if (decoded is List && decoded.isNotEmpty) {
          _savedLocations
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map>()
                  .map((m) => DeviceLocation.fromJson(Map<String, dynamic>.from(m))),
            );
          _selectedLocation = _savedLocations.first;
        }
      }

      final rawPayments = prefs.getString(_paymentsKey);
      if (rawPayments != null && rawPayments.isNotEmpty) {
        final decoded = jsonDecode(rawPayments);
        if (decoded is List && decoded.isNotEmpty) {
          _paymentMethods
            ..clear()
            ..addAll(
              decoded.whereType<Map>().map(
                    (m) =>
                        SavedPaymentMethod.fromJson(Map<String, dynamic>.from(m)),
                  ),
            );
          _selectedPaymentId = _paymentMethods.first.id;
        }
      }

      _recordAction(
        'INIT_STORE',
        'Loaded ${_dishes.length} dishes, ${_savedLocations.length} locations, ${_paymentMethods.length} payments',
      );
      notifyListeners();
    } catch (e, st) {
      errorTelemetry.recordError(
        source: 'QuickBiteStore.initialize',
        error: e,
        stackTrace: st,
      );
    }
  }

  // --- Dynamic Menu CRUD ---

  Future<MenuDish> addDish({
    required String name,
    required String restaurantName,
    required double priceInr,
    required FoodCategory category,
    required bool isVeg,
    String description = '',
    int prepMinutes = 15,
  }) async {
    _idCounter++;
    final dish = MenuDish(
      id: 'dish_custom_${DateTime.now().microsecondsSinceEpoch}_$_idCounter',
      restaurantId: 'rest_custom',
      restaurantName: restaurantName.trim().isEmpty
          ? 'Chef Special Kitchen'
          : restaurantName.trim(),
      name: name.trim(),
      description: description.trim().isEmpty
          ? 'Freshly prepared ${isVeg ? 'vegetarian' : 'house special'} dish.'
          : description.trim(),
      priceInr: double.parse(priceInr.toStringAsFixed(0)),
      category: category,
      isVeg: isVeg,
      rating: 4.8,
      prepMinutes: prepMinutes,
      icon: category.defaultIcon,
      isAvailable: true,
      isCustom: true,
    );

    _dishes.insert(0, dish);
    _recordAction('MENU_ADD', '${dish.name} (₹${dish.priceInr.round()})');
    notifyListeners();
    await _persistList(_menuKey, _dishes.map((d) => d.toJson()).toList());
    return dish;
  }

  Future<void> toggleDishAvailability(String dishId) async {
    final idx = _dishes.indexWhere((d) => d.id == dishId);
    if (idx == -1) return;

    final nextAvail = !_dishes[idx].isAvailable;
    _dishes[idx] = _dishes[idx].copyWith(isAvailable: nextAvail);
    if (!nextAvail) {
      _cart.removeWhere((c) => c.dish.id == dishId);
    }
    _recordAction(
      'MENU_AVAILABILITY',
      '${_dishes[idx].name} -> ${nextAvail ? 'Available' : 'Unavailable'}',
    );
    notifyListeners();
    await _persistList(_menuKey, _dishes.map((d) => d.toJson()).toList());
  }

  Future<void> deleteDish(String dishId) async {
    final idx = _dishes.indexWhere((d) => d.id == dishId);
    if (idx == -1) return;
    final removed = _dishes.removeAt(idx);
    _cart.removeWhere((c) => c.dish.id == dishId);
    _recordAction('MENU_DELETE', removed.name);
    notifyListeners();
    await _persistList(_menuKey, _dishes.map((d) => d.toJson()).toList());
  }

  Future<void> restoreDefaultMenu() async {
    final customOnly = _dishes.where((d) => d.isCustom).toList();
    _dishes
      ..clear()
      ..addAll(customOnly)
      ..addAll(_defaultDishes());
    _recordAction('MENU_RESTORE', 'Restored default menu catalog');
    notifyListeners();
    await _persistList(_menuKey, _dishes.map((d) => d.toJson()).toList());
  }

  // --- Dynamic Delivery Locations ---

  Future<DeviceLocation> addCustomLocation({
    required String label,
    required String addressLine,
    double? latitude,
    double? longitude,
  }) async {
    _idCounter++;
    final loc = DeviceLocation(
      id: 'loc_${DateTime.now().microsecondsSinceEpoch}_$_idCounter',
      latitude: latitude ?? _selectedLocation.latitude,
      longitude: longitude ?? _selectedLocation.longitude,
      accuracyMeters: 12,
      label: label.trim(),
      addressLine: addressLine.trim(),
      capturedAt: DateTime.now(),
      isMockPreset: false,
      isCustom: true,
    );

    _savedLocations.insert(0, loc);
    _selectedLocation = loc;
    _recordAction('LOCATION_ADD', loc.label);
    notifyListeners();
    await _persistList(
      _locationsKey,
      _savedLocations.map((l) => l.toJson()).toList(),
    );
    return loc;
  }

  void selectLocation(DeviceLocation location) {
    _selectedLocation = location;
    _recordAction('LOCATION_SELECT', location.label);
    notifyListeners();
  }

  Future<void> deleteSavedLocation(String id) async {
    if (_savedLocations.length <= 1) return;
    _savedLocations.removeWhere((l) => l.id == id);
    if (_selectedLocation.id == id) {
      _selectedLocation = _savedLocations.first;
    }
    _recordAction('LOCATION_DELETE', id);
    notifyListeners();
    await _persistList(
      _locationsKey,
      _savedLocations.map((l) => l.toJson()).toList(),
    );
  }

  // --- Dynamic Payment Methods ---

  Future<SavedPaymentMethod> addPaymentMethod({
    required PaymentChannel channel,
    required String label,
    required String detail,
  }) async {
    _idCounter++;
    final method = SavedPaymentMethod(
      id: 'pay_${DateTime.now().microsecondsSinceEpoch}_$_idCounter',
      channel: channel,
      label: label.trim(),
      detail: detail.trim(),
      isCustom: true,
    );
    _paymentMethods.add(method);
    _selectedPaymentId = method.id;
    _recordAction('PAYMENT_ADD', method.displayName);
    notifyListeners();
    await _persistList(
      _paymentsKey,
      _paymentMethods.map((m) => m.toJson()).toList(),
    );
    return method;
  }

  void selectPaymentMethod(String id) {
    if (!_paymentMethods.any((m) => m.id == id)) return;
    _selectedPaymentId = id;
    _recordAction('PAYMENT_SELECT', selectedPaymentMethod.displayName);
    notifyListeners();
  }

  Future<void> deletePaymentMethod(String id) async {
    if (_paymentMethods.length <= 1) return;
    _paymentMethods.removeWhere((m) => m.id == id);
    if (_selectedPaymentId == id) {
      _selectedPaymentId = _paymentMethods.first.id;
    }
    _recordAction('PAYMENT_DELETE', id);
    notifyListeners();
    await _persistList(
      _paymentsKey,
      _paymentMethods.map((m) => m.toJson()).toList(),
    );
  }

  // --- Filters, Favorites & Cart ---

  void setCategory(FoodCategory category) {
    _selectedCategory = category;
    _recordAction('FILTER_CATEGORY', category.label);
    notifyListeners();
  }

  void toggleVegOnly(bool value) {
    _vegOnly = value;
    _recordAction('TOGGLE_VEG', value ? 'Veg only' : 'All items');
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> toggleFavorite(String restaurantId) async {
    if (_favoriteIds.contains(restaurantId)) {
      _favoriteIds.remove(restaurantId);
      _recordAction('UNFAVORITE', restaurantId);
    } else {
      _favoriteIds.add(restaurantId);
      _recordAction('FAVORITE', restaurantId);
    }
    notifyListeners();
    try {
      final prefs = await _prefsProvider();
      await prefs.setString(
        _favoritesKey,
        jsonEncode(_favoriteIds.toList(growable: false)),
      );
    } catch (e, st) {
      errorTelemetry.recordError(
        source: 'QuickBiteStore.toggleFavorite',
        error: e,
        stackTrace: st,
      );
    }
  }

  void addToCart(MenuDish dish, {bool extraTopping = false}) {
    if (!dish.isAvailable) return;
    final key = '${dish.id}_${extraTopping ? 'extra' : 'std'}';
    final idx = _cart.indexWhere((c) => c.lineKey == key);
    if (idx == -1) {
      _cart.add(CartItem(dish: dish, quantity: 1, extraTopping: extraTopping));
    } else {
      _cart[idx] = _cart[idx].copyWith(quantity: _cart[idx].quantity + 1);
    }
    _recordAction('CART_ADD', '${dish.name} (qty: $cartCount)');
    notifyListeners();
  }

  void decrementCartItem(String lineKey) {
    final idx = _cart.indexWhere((c) => c.lineKey == lineKey);
    if (idx == -1) return;
    final current = _cart[idx];
    if (current.quantity <= 1) {
      _cart.removeAt(idx);
    } else {
      _cart[idx] = current.copyWith(quantity: current.quantity - 1);
    }
    _recordAction('CART_DECREMENT', lineKey);
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    _couponCode = '';
    _recordAction('CART_CLEAR', 'Emptied cart');
    notifyListeners();
  }

  String applyCoupon(String code) {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) {
      _couponCode = '';
      notifyListeners();
      return 'Coupon cleared.';
    }
    if (normalized == 'WELCOME50' && cartSubtotalInr < 150) {
      return 'WELCOME50 requires minimum order of ₹150.';
    }
    if (normalized != 'WELCOME50' && normalized != 'QUICK20') {
      return 'Invalid coupon. Try WELCOME50 or QUICK20.';
    }
    _couponCode = normalized;
    _recordAction('APPLY_COUPON', normalized);
    notifyListeners();
    return 'Coupon $normalized applied!';
  }

  // --- Hardware & Orders ---

  Future<String?> detectLiveGpsLocation() async {
    _isDetectingLocation = true;
    notifyListeners();

    try {
      final location = await _hardware.getCurrentLocation();
      _selectedLocation = location;
      _locationPermission = DevicePermissionState.granted;
      _recordAction('GPS_FIX', location.formattedCoords);
      return null;
    } catch (e, st) {
      _locationPermission = DevicePermissionState.denied;
      errorTelemetry.recordError(
        source: 'Hardware.Geolocation',
        error: e,
        stackTrace: st,
      );
      return e.toString();
    } finally {
      _isDetectingLocation = false;
      notifyListeners();
    }
  }

  Future<PickedPhoto?> captureOrPickPhoto({required bool fromCamera}) async {
    try {
      final photo = await _hardware.pickImage(preferCamera: fromCamera);
      if (photo != null) {
        if (fromCamera) {
          _cameraPermission = DevicePermissionState.granted;
        } else {
          _galleryPermission = DevicePermissionState.granted;
        }
        _recordAction(
          fromCamera ? 'CAMERA_CAPTURE' : 'GALLERY_PICK',
          '${photo.fileName} (${photo.bytes.lengthInBytes} bytes)',
        );
        notifyListeners();
      }
      return photo;
    } catch (e, st) {
      errorTelemetry.recordError(
        source: fromCamera ? 'Hardware.Camera' : 'Hardware.Gallery',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  Future<DevicePermissionState> requestNotifications() async {
    final status = await _hardware.requestNotificationPermission();
    _notificationPermission = status;
    _recordAction('PERMISSION_NOTIFICATIONS', status.label);
    notifyListeners();
    return status;
  }

  Future<FoodOrder?> placeOrder() async {
    if (_cart.isEmpty) return null;

    _orderCounter++;
    final order = FoodOrder(
      id: 'QB-$_orderCounter',
      items: List<CartItem>.from(_cart),
      subtotalInr: cartSubtotalInr,
      gstInr: cartGstInr,
      deliveryFeeInr: cartDeliveryFeeInr,
      discountInr: cartDiscountInr,
      totalInr: cartGrandTotalInr,
      paymentMethod: paymentMethod,
      deliveryLocation: _selectedLocation,
      status: OrderStatus.placed,
      placedAt: DateTime.now(),
    );

    _orders.insert(0, order);
    _cart.clear();
    _couponCode = '';
    _recordAction(
      'ORDER_PLACED',
      '${order.id} • ₹${order.totalInr.round()} (${order.paymentMethod})',
    );
    notifyListeners();

    await _hardware.showSystemNotification(
      title: 'QuickBite Order ${order.id}',
      body: 'Order placed for ₹${order.totalInr.round()} — preparing soon!',
    );

    return order;
  }

  Future<void> advanceOrderStatus(String orderId) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;

    final current = _orders[idx];
    final nextStatus = switch (current.status) {
      OrderStatus.placed => OrderStatus.preparing,
      OrderStatus.preparing => OrderStatus.outForDelivery,
      OrderStatus.outForDelivery => OrderStatus.delivered,
      OrderStatus.delivered => OrderStatus.delivered,
    };

    if (nextStatus == current.status) return;

    _orders[idx] = current.copyWith(status: nextStatus);
    _recordAction('ORDER_STATUS', '$orderId -> ${nextStatus.label}');
    notifyListeners();

    await _hardware.showSystemNotification(
      title: 'QuickBite $orderId Update',
      body: nextStatus.label,
    );
  }

  void attachOrderReviewPhoto({
    required String orderId,
    required PickedPhoto photo,
    String note = '',
  }) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;
    _orders[idx] = _orders[idx].copyWith(
      reviewPhoto: photo,
      reviewNote: note.trim(),
    );
    _recordAction('ORDER_PHOTO_ATTACHED', '$orderId • ${photo.sourceLabel}');
    notifyListeners();
  }

  void triggerTestError() {
    try {
      throw StateError(
        'Simulated diagnostics exception for error-boundary verification.',
      );
    } catch (e, st) {
      errorTelemetry.recordError(
        source: 'Diagnostics.SimulatedError',
        error: e,
        stackTrace: st,
      );
      _recordAction('ERROR_CAPTURED', e.toString());
      notifyListeners();
    }
  }

  Future<void> _persistList(String key, List<Map<String, dynamic>> items) async {
    try {
      final prefs = await _prefsProvider();
      await prefs.setString(key, jsonEncode(items));
    } catch (e, st) {
      errorTelemetry.recordError(
        source: 'QuickBiteStore.persist',
        error: e,
        stackTrace: st,
      );
    }
  }

  void _recordAction(String action, String detail) {
    _actionLogs.insert(
      0,
      StoreActionLog(
        action: action,
        detail: detail,
        timestamp: DateTime.now(),
      ),
    );
    if (_actionLogs.length > 40) {
      _actionLogs.removeRange(40, _actionLogs.length);
    }
  }

  static List<Restaurant> _defaultRestaurants() {
    return const [
      Restaurant(
        id: 'rest_madras',
        name: 'Madras Spice Kitchen',
        cuisine: 'South Indian • Tiffin',
        rating: 4.8,
        deliveryMinutes: 22,
        distanceKm: 1.8,
        accentColor: Color(0xFFEA580C),
      ),
      Restaurant(
        id: 'rest_royal',
        name: 'Royal Handi Biryani',
        cuisine: 'Hyderabadi • Mughlai',
        rating: 4.6,
        deliveryMinutes: 30,
        distanceKm: 3.1,
        accentColor: Color(0xFFB45309),
      ),
      Restaurant(
        id: 'rest_oven',
        name: 'Artisan Brick Oven',
        cuisine: 'Wood-Fired Pizza • Shakes',
        rating: 4.7,
        deliveryMinutes: 26,
        distanceKm: 2.4,
        accentColor: Color(0xFFDC2626),
      ),
    ];
  }

  static List<MenuDish> _defaultDishes() {
    return const [
      MenuDish(
        id: 'dish_dosa',
        restaurantId: 'rest_madras',
        restaurantName: 'Madras Spice Kitchen',
        name: 'Ghee Roast Masala Dosa',
        description:
            'Crispy dosa with spiced potato masala, sambar & 3 chutneys.',
        priceInr: 140,
        category: FoodCategory.southIndian,
        isVeg: true,
        rating: 4.9,
        prepMinutes: 12,
        icon: Icons.bakery_dining_outlined,
      ),
      MenuDish(
        id: 'dish_idli',
        restaurantId: 'rest_madras',
        restaurantName: 'Madras Spice Kitchen',
        name: 'Podi Mini Idli Platter',
        description:
            '12 mini idlis tossed in homemade gun-powder & pure ghee.',
        priceInr: 110,
        category: FoodCategory.southIndian,
        isVeg: true,
        rating: 4.7,
        prepMinutes: 10,
        icon: Icons.rice_bowl_outlined,
      ),
      MenuDish(
        id: 'dish_coffee',
        restaurantId: 'rest_madras',
        restaurantName: 'Madras Spice Kitchen',
        name: 'Kumbakonam Filter Coffee',
        description: 'Traditional brass-dabara frothy decoction filter coffee.',
        priceInr: 65,
        category: FoodCategory.beverages,
        isVeg: true,
        rating: 4.9,
        prepMinutes: 5,
        icon: Icons.coffee_outlined,
      ),
      MenuDish(
        id: 'dish_cbiryani',
        restaurantId: 'rest_royal',
        restaurantName: 'Royal Handi Biryani',
        name: 'Chicken Dum Biryani',
        description:
            'Slow-cooked saffron basmati rice with tender masala chicken & raita.',
        priceInr: 290,
        category: FoodCategory.biryani,
        isVeg: false,
        rating: 4.8,
        prepMinutes: 20,
        icon: Icons.dinner_dining_outlined,
      ),
      MenuDish(
        id: 'dish_pbiryani',
        restaurantId: 'rest_royal',
        restaurantName: 'Royal Handi Biryani',
        name: 'Paneer Tikka Subz Biryani',
        description:
            'Char-grilled paneer cubes layered with aromatic spices & raita.',
        priceInr: 250,
        category: FoodCategory.biryani,
        isVeg: true,
        rating: 4.5,
        prepMinutes: 18,
        icon: Icons.rice_bowl,
      ),
      MenuDish(
        id: 'dish_pizza',
        restaurantId: 'rest_oven',
        restaurantName: 'Artisan Brick Oven',
        name: 'Margherita Basil Pizza',
        description:
            'Hand-stretched sourdough crust with San Marzano sauce & mozzarella.',
        priceInr: 320,
        category: FoodCategory.pizza,
        isVeg: true,
        rating: 4.7,
        prepMinutes: 16,
        icon: Icons.local_pizza_outlined,
      ),
      MenuDish(
        id: 'dish_brownie',
        restaurantId: 'rest_oven',
        restaurantName: 'Artisan Brick Oven',
        name: 'Belgian Chocolate Lava Cake',
        description:
            'Warm molten dark chocolate cake with vanilla bean drizzle.',
        priceInr: 160,
        category: FoodCategory.desserts,
        isVeg: true,
        rating: 4.8,
        prepMinutes: 10,
        icon: Icons.cake_outlined,
      ),
    ];
  }

  static List<DeviceLocation> _defaultLocations() {
    final now = DateTime.now();
    return [
      DeviceLocation(
        id: 'loc_chennai',
        latitude: 13.0850,
        longitude: 80.2101,
        accuracyMeters: 15,
        label: 'Anna Nagar, Chennai',
        addressLine: '2nd Avenue, Anna Nagar',
        capturedAt: now,
        isMockPreset: true,
        isCustom: false,
      ),
      DeviceLocation(
        id: 'loc_blr',
        latitude: 12.9784,
        longitude: 77.6408,
        accuracyMeters: 15,
        label: 'Indiranagar, Bengaluru',
        addressLine: '100 Feet Road, Indiranagar',
        capturedAt: now,
        isMockPreset: true,
        isCustom: false,
      ),
      DeviceLocation(
        id: 'loc_mum',
        latitude: 19.0596,
        longitude: 72.8295,
        accuracyMeters: 15,
        label: 'Bandra West, Mumbai',
        addressLine: 'Hill Road, Bandra West',
        capturedAt: now,
        isMockPreset: true,
        isCustom: false,
      ),
    ];
  }

  static List<SavedPaymentMethod> _defaultPaymentMethods() {
    return const [
      SavedPaymentMethod(
        id: 'pay_upi_default',
        channel: PaymentChannel.upi,
        label: 'UPI Instant',
        detail: 'GPay / PhonePe',
      ),
      SavedPaymentMethod(
        id: 'pay_card_default',
        channel: PaymentChannel.card,
        label: 'Credit / Debit Card',
        detail: 'Visa •••• 4242',
      ),
      SavedPaymentMethod(
        id: 'pay_cod_default',
        channel: PaymentChannel.cod,
        label: 'Cash on Delivery',
        detail: 'Pay at doorstep',
      ),
    ];
  }
}
