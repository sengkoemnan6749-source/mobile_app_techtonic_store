import 'cart_item.dart';
import 'product.dart';

class SavedAddress {
  final String id;
  final String title;
  final bool isDefault;
  final String fullName;
  final String phone;
  final String address;
  final String city;
  final String province;
  final String postalCode;

  const SavedAddress({
    required this.id,
    required this.title,
    required this.isDefault,
    required this.fullName,
    required this.phone,
    required this.address,
    required this.city,
    required this.province,
    required this.postalCode,
  });

  factory SavedAddress.fromJson(Map<String, dynamic> json) {
    return SavedAddress(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['label'] ?? 'Delivery Address').toString(),
      isDefault: json['isDefault'] == true,
      fullName: (json['fullName'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      province: (json['province'] ?? 'Phnom Penh').toString(),
      postalCode: (json['postalCode'] ?? '12000').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'title': title,
      'isDefault': isDefault,
      'fullName': fullName,
      'phone': phone,
      'address': address,
      'city': city,
      'province': province,
      'postalCode': postalCode,
    };
  }

  SavedAddress copyWith({
    String? id,
    String? title,
    bool? isDefault,
    String? fullName,
    String? phone,
    String? address,
    String? city,
    String? province,
    String? postalCode,
  }) {
    return SavedAddress(
      id: id ?? this.id,
      title: title ?? this.title,
      isDefault: isDefault ?? this.isDefault,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      city: city ?? this.city,
      province: province ?? this.province,
      postalCode: postalCode ?? this.postalCode,
    );
  }
}

class UserProfile {
  final String id;
  final String uid;
  final String name;
  final String fullName;
  final String email;
  final String phone;
  final String avatar;
  final String role;
  final String status;
  final String preferredLanguage;
  final int ordersCount;
  final double totalSpent;
  final String memberSince;
  final List<SavedAddress> savedAddresses;
  final List<CartItem> cart;
  final List<ProductModel> wishlist;

  const UserProfile({
    required this.id,
    required this.uid,
    required this.name,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.avatar,
    required this.role,
    required this.status,
    required this.preferredLanguage,
    required this.ordersCount,
    required this.totalSpent,
    required this.memberSince,
    required this.savedAddresses,
    required this.cart,
    required this.wishlist,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawAddrs = json['savedAddresses'] ?? json['addresses'];
    final addresses = rawAddrs is List
        ? rawAddrs.whereType<Map<String, dynamic>>().map(SavedAddress.fromJson).toList()
        : <SavedAddress>[];

    final rawCart = json['cart'];
    final cart = rawCart is List
        ? rawCart.whereType<Map<String, dynamic>>().map(CartItem.fromJson).toList()
        : <CartItem>[];

    final rawWish = json['wishlist'];
    final wishlist = rawWish is List
        ? rawWish.whereType<Map<String, dynamic>>().map(ProductModel.fromJson).toList()
        : <ProductModel>[];

    final full = (json['fullName'] ?? json['name'] ?? 'TechTonic Member').toString();

    return UserProfile(
      id: (json['id'] ?? json['uid'] ?? '').toString(),
      uid: (json['uid'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? full).toString(),
      fullName: full,
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      avatar: (json['avatar'] ?? '').toString(),
      role: (json['role'] ?? 'customer').toString(),
      status: (json['status'] ?? 'Active').toString(),
      preferredLanguage: (json['preferredLanguage'] ?? 'en').toString(),
      ordersCount: (json['ordersCount'] is num) ? (json['ordersCount'] as num).toInt() : 0,
      totalSpent: (json['totalSpent'] is num) ? (json['totalSpent'] as num).toDouble() : 0.0,
      memberSince: (json['memberSince'] ?? '').toString(),
      savedAddresses: addresses,
      cart: cart,
      wishlist: wishlist,
    );
  }

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? avatar,
    String? preferredLanguage,
    List<SavedAddress>? savedAddresses,
    List<CartItem>? cart,
    List<ProductModel>? wishlist,
  }) {
    return UserProfile(
      id: id,
      uid: uid,
      name: fullName ?? name,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone ?? this.phone,
      avatar: avatar ?? this.avatar,
      role: role,
      status: status,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      ordersCount: ordersCount,
      totalSpent: totalSpent,
      memberSince: memberSince,
      savedAddresses: savedAddresses ?? this.savedAddresses,
      cart: cart ?? this.cart,
      wishlist: wishlist ?? this.wishlist,
    );
  }
}

class TwoFactorStatus {
  final bool enabled;
  final bool verified;
  final int remainingRecoveryCodes;

  const TwoFactorStatus({
    required this.enabled,
    required this.verified,
    required this.remainingRecoveryCodes,
  });

  factory TwoFactorStatus.fromJson(Map<String, dynamic> json) {
    return TwoFactorStatus(
      enabled: json['enabled'] == true,
      verified: json['verified'] == true,
      remainingRecoveryCodes: (json['remainingRecoveryCodes'] is num)
          ? (json['remainingRecoveryCodes'] as num).toInt()
          : 0,
    );
  }
}

class TwoFactorSetupData {
  final String secret;
  final String otpauthUrl;
  final String? qrDataUrl;

  const TwoFactorSetupData({
    required this.secret,
    required this.otpauthUrl,
    this.qrDataUrl,
  });

  factory TwoFactorSetupData.fromJson(Map<String, dynamic> json) {
    return TwoFactorSetupData(
      secret: (json['secret'] ?? '').toString(),
      otpauthUrl: (json['otpauthUrl'] ?? '').toString(),
      qrDataUrl: json['qrDataUrl']?.toString(),
    );
  }
}
