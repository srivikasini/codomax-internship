import 'package:material_ui/material_ui.dart';

import '../services/hardware_bridge.dart';

/// Menu food categories for QuickBite filtering.
enum FoodCategory {
  all,
  southIndian,
  biryani,
  pizza,
  desserts,
  beverages;

  String get label {
    switch (this) {
      case FoodCategory.all:
        return 'All';
      case FoodCategory.southIndian:
        return 'South Indian';
      case FoodCategory.biryani:
        return 'Biryani';
      case FoodCategory.pizza:
        return 'Pizza';
      case FoodCategory.desserts:
        return 'Desserts';
      case FoodCategory.beverages:
        return 'Beverages';
    }
  }
}

/// Dish item offered by a restaurant.
class MenuDish {
  const MenuDish({
    required this.id,
    required this.restaurantId,
    required this.restaurantName,
    required this.name,
    required this.description,
    required this.priceInr,
    required this.category,
    required this.isVeg,
    required this.rating,
    required this.prepMinutes,
    required this.icon,
  });

  final String id;
  final String restaurantId;
  final String restaurantName;
  final String name;
  final String description;
  final double priceInr;
  final FoodCategory category;
  final bool isVeg;
  final double rating;
  final int prepMinutes;
  final IconData icon;
}

/// Partner restaurant catalog item.
class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.cuisine,
    required this.rating,
    required this.deliveryMinutes,
    required this.distanceKm,
    required this.accentColor,
    required this.dishes,
  });

  final String id;
  final String name;
  final String cuisine;
  final double rating;
  final int deliveryMinutes;
  final double distanceKm;
  final Color accentColor;
  final List<MenuDish> dishes;
}

/// Cart line item with optional add-on customization.
class CartItem {
  const CartItem({
    required this.dish,
    required this.quantity,
    this.extraTopping = false,
  });

  static const double extraToppingPriceInr = 40.0;

  final MenuDish dish;
  final int quantity;
  final bool extraTopping;

  String get lineKey => '${dish.id}_${extraTopping ? 'extra' : 'std'}';

  double get unitPriceInr =>
      dish.priceInr + (extraTopping ? extraToppingPriceInr : 0.0);

  double get lineTotalInr => unitPriceInr * quantity;

  CartItem copyWith({
    int? quantity,
    bool? extraTopping,
  }) {
    return CartItem(
      dish: dish,
      quantity: quantity ?? this.quantity,
      extraTopping: extraTopping ?? this.extraTopping,
    );
  }
}

/// Live order lifecycle states.
enum OrderStatus {
  placed,
  preparing,
  outForDelivery,
  delivered;

  String get label {
    switch (this) {
      case OrderStatus.placed:
        return 'Order Placed';
      case OrderStatus.preparing:
        return 'Preparing in Kitchen';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery';
      case OrderStatus.delivered:
        return 'Delivered';
    }
  }
}

/// Completed or active food order with GPS location and optional photo review.
class FoodOrder {
  const FoodOrder({
    required this.id,
    required this.items,
    required this.subtotalInr,
    required this.gstInr,
    required this.deliveryFeeInr,
    required this.discountInr,
    required this.totalInr,
    required this.paymentMethod,
    required this.deliveryLocation,
    required this.status,
    required this.placedAt,
    this.reviewPhoto,
    this.reviewNote = '',
  });

  final String id;
  final List<CartItem> items;
  final double subtotalInr;
  final double gstInr;
  final double deliveryFeeInr;
  final double discountInr;
  final double totalInr;
  final String paymentMethod;
  final DeviceLocation deliveryLocation;
  final OrderStatus status;
  final DateTime placedAt;
  final PickedPhoto? reviewPhoto;
  final String reviewNote;

  int get totalItemCount => items.fold<int>(0, (sum, i) => sum + i.quantity);

  FoodOrder copyWith({
    OrderStatus? status,
    PickedPhoto? reviewPhoto,
    String? reviewNote,
  }) {
    return FoodOrder(
      id: id,
      items: items,
      subtotalInr: subtotalInr,
      gstInr: gstInr,
      deliveryFeeInr: deliveryFeeInr,
      discountInr: discountInr,
      totalInr: totalInr,
      paymentMethod: paymentMethod,
      deliveryLocation: deliveryLocation,
      status: status ?? this.status,
      placedAt: placedAt,
      reviewPhoto: reviewPhoto ?? this.reviewPhoto,
      reviewNote: reviewNote ?? this.reviewNote,
    );
  }
}

/// Middleware action trace entry for inspecting state transitions.
class StoreActionLog {
  const StoreActionLog({
    required this.action,
    required this.detail,
    required this.timestamp,
  });

  final String action;
  final String detail;
  final DateTime timestamp;
}
