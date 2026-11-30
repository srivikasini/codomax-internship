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

  IconData get defaultIcon {
    switch (this) {
      case FoodCategory.all:
        return Icons.restaurant_menu_outlined;
      case FoodCategory.southIndian:
        return Icons.bakery_dining_outlined;
      case FoodCategory.biryani:
        return Icons.dinner_dining_outlined;
      case FoodCategory.pizza:
        return Icons.local_pizza_outlined;
      case FoodCategory.desserts:
        return Icons.cake_outlined;
      case FoodCategory.beverages:
        return Icons.coffee_outlined;
    }
  }

  static List<FoodCategory> get selectable => const [
        FoodCategory.southIndian,
        FoodCategory.biryani,
        FoodCategory.pizza,
        FoodCategory.desserts,
        FoodCategory.beverages,
      ];

  static FoodCategory fromString(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    for (final cat in FoodCategory.values) {
      if (cat.name.toLowerCase() == normalized ||
          cat.label.toLowerCase() == normalized) {
        return cat;
      }
    }
    return FoodCategory.southIndian;
  }
}

/// Supported payment channels in QuickBite.
enum PaymentChannel {
  upi,
  card,
  netBanking,
  wallet,
  cod;

  String get label {
    switch (this) {
      case PaymentChannel.upi:
        return 'UPI';
      case PaymentChannel.card:
        return 'Card';
      case PaymentChannel.netBanking:
        return 'NetBanking';
      case PaymentChannel.wallet:
        return 'Wallet';
      case PaymentChannel.cod:
        return 'Cash on Delivery';
    }
  }

  IconData get icon {
    switch (this) {
      case PaymentChannel.upi:
        return Icons.qr_code_2;
      case PaymentChannel.card:
        return Icons.credit_card_outlined;
      case PaymentChannel.netBanking:
        return Icons.account_balance_outlined;
      case PaymentChannel.wallet:
        return Icons.account_balance_wallet_outlined;
      case PaymentChannel.cod:
        return Icons.payments_outlined;
    }
  }

  static PaymentChannel fromString(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    for (final c in PaymentChannel.values) {
      if (c.name.toLowerCase() == normalized ||
          c.label.toLowerCase() == normalized) {
        return c;
      }
    }
    return PaymentChannel.upi;
  }
}

/// Persisted payment option configured by the user.
class SavedPaymentMethod {
  const SavedPaymentMethod({
    required this.id,
    required this.channel,
    required this.label,
    required this.detail,
    this.isCustom = false,
  });

  final String id;
  final PaymentChannel channel;
  final String label;
  final String detail;
  final bool isCustom;

  String get displayName =>
      detail.isNotEmpty ? '$label ($detail)' : label;

  Map<String, dynamic> toJson() => {
        'id': id,
        'channel': channel.name,
        'label': label,
        'detail': detail,
        'isCustom': isCustom,
      };

  factory SavedPaymentMethod.fromJson(Map<String, dynamic> json) {
    return SavedPaymentMethod(
      id: (json['id'] as String?) ?? '',
      channel: PaymentChannel.fromString(json['channel'] as String?),
      label: (json['label'] as String?) ?? 'UPI',
      detail: (json['detail'] as String?) ?? '',
      isCustom: json['isCustom'] as bool? ?? true,
    );
  }
}

/// Dish item offered on the menu (supports custom creation, availability, and deletion).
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
    this.isAvailable = true,
    this.isCustom = false,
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
  final bool isAvailable;
  final bool isCustom;

  MenuDish copyWith({
    String? name,
    String? description,
    double? priceInr,
    FoodCategory? category,
    bool? isVeg,
    bool? isAvailable,
  }) {
    return MenuDish(
      id: id,
      restaurantId: restaurantId,
      restaurantName: restaurantName,
      name: name ?? this.name,
      description: description ?? this.description,
      priceInr: priceInr ?? this.priceInr,
      category: category ?? this.category,
      isVeg: isVeg ?? this.isVeg,
      rating: rating,
      prepMinutes: prepMinutes,
      icon: icon,
      isAvailable: isAvailable ?? this.isAvailable,
      isCustom: isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
        'name': name,
        'description': description,
        'priceInr': priceInr,
        'category': category.name,
        'isVeg': isVeg,
        'rating': rating,
        'prepMinutes': prepMinutes,
        'isAvailable': isAvailable,
        'isCustom': isCustom,
      };

  factory MenuDish.fromJson(Map<String, dynamic> json) {
    final category = FoodCategory.fromString(json['category'] as String?);
    return MenuDish(
      id: (json['id'] as String?) ?? '',
      restaurantId: (json['restaurantId'] as String?) ?? 'rest_custom',
      restaurantName:
          (json['restaurantName'] as String?) ?? 'Chef Special Kitchen',
      name: (json['name'] as String?) ?? 'Special Dish',
      description: (json['description'] as String?) ?? '',
      priceInr: (json['priceInr'] as num?)?.toDouble() ?? 100.0,
      category: category,
      isVeg: json['isVeg'] as bool? ?? true,
      rating: (json['rating'] as num?)?.toDouble() ?? 4.7,
      prepMinutes: (json['prepMinutes'] as num?)?.toInt() ?? 15,
      icon: category.defaultIcon,
      isAvailable: json['isAvailable'] as bool? ?? true,
      isCustom: json['isCustom'] as bool? ?? false,
    );
  }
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
  });

  final String id;
  final String name;
  final String cuisine;
  final double rating;
  final int deliveryMinutes;
  final double distanceKm;
  final Color accentColor;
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
