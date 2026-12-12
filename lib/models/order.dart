import '../core/utils/formatters.dart';

class ShippingAddress {
  final String fullName;
  final String phone;
  final String email;
  final String address;
  final String city;
  final String province;
  final String postalCode;
  final String? deliveryPartner;

  const ShippingAddress({
    required this.fullName,
    required this.phone,
    this.email = '',
    required this.address,
    required this.city,
    this.province = 'Phnom Penh',
    this.postalCode = '12000',
    this.deliveryPartner,
  });

  factory ShippingAddress.fromJson(Map<String, dynamic> json) {
    return ShippingAddress(
      fullName: (json['fullName'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      province: (json['province'] ?? 'Phnom Penh').toString(),
      postalCode: (json['postalCode'] ?? '12000').toString(),
      deliveryPartner: json['deliveryPartner']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName,
      'phone': phone,
      if (email.isNotEmpty) 'email': email,
      'address': address,
      'city': city,
      'province': province,
      'postalCode': postalCode,
      if (deliveryPartner != null) 'deliveryPartner': deliveryPartner,
    };
  }
}

class OrderItem {
  final String id;
  final String name;
  final String? variant;
  final double price;
  final int quantity;
  final double lineTotal;
  final String image;

  const OrderItem({
    required this.id,
    required this.name,
    this.variant,
    required this.price,
    required this.quantity,
    required this.lineTotal,
    required this.image,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final qty = (json['quantity'] is num) ? (json['quantity'] as num).toInt() : 1;
    final price = (json['price'] is num) ? (json['price'] as num).toDouble() : 0.0;
    final lineTotal = (json['lineTotal'] is num) ? (json['lineTotal'] as num).toDouble() : price * qty;
    return OrderItem(
      id: (json['id'] ?? json['productId'] ?? '').toString(),
      name: (json['name'] ?? 'Item').toString(),
      variant: (json['variant'] ?? json['selectedVariant'])?.toString(),
      price: price,
      quantity: qty,
      lineTotal: lineTotal,
      image: AppFormatters.resolveImageUrl(json['image']?.toString()),
    );
  }
}

class TrackingEvent {
  final String status;
  final String location;
  final String note;
  final String timestamp;

  const TrackingEvent({
    required this.status,
    required this.location,
    required this.note,
    required this.timestamp,
  });

  factory TrackingEvent.fromJson(Map<String, dynamic> json) {
    return TrackingEvent(
      status: (json['status'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      timestamp: (json['timestamp'] ?? '').toString(),
    );
  }
}

class OrderTrackingInfo {
  final String courier;
  final String courierWebsite;
  final String trackingCode;
  final String estimatedDelivery;
  final String driverName;
  final String driverPhone;
  final List<TrackingEvent> events;

  const OrderTrackingInfo({
    required this.courier,
    required this.courierWebsite,
    required this.trackingCode,
    required this.estimatedDelivery,
    required this.driverName,
    required this.driverPhone,
    required this.events,
  });

  factory OrderTrackingInfo.fromJson(Map<String, dynamic> json) {
    final rawEvents = json['events'];
    final events = rawEvents is List
        ? rawEvents.whereType<Map<String, dynamic>>().map(TrackingEvent.fromJson).toList()
        : <TrackingEvent>[];

    return OrderTrackingInfo(
      courier: (json['courier'] ?? 'Vireak Buntham Express (VET)').toString(),
      courierWebsite: (json['courierWebsite'] ?? '').toString(),
      trackingCode: (json['trackingCode'] ?? '').toString(),
      estimatedDelivery: (json['estimatedDelivery'] ?? '1 - 2 Business Days').toString(),
      driverName: (json['driverName'] ?? 'Pending Driver Assignment').toString(),
      driverPhone: (json['driverPhone'] ?? 'Pending').toString(),
      events: events,
    );
  }
}

class OrderModel {
  final String id;
  final String? userId;
  final String createdAt;
  final String? updatedAt;
  final String status;
  final int stepIndex;
  final String paymentMethod;
  final String paymentStatus;
  final String? payerAccountName;
  final String? transactionId;
  final double subtotal;
  final double shippingFee;
  final String? deliveryPartnerId;
  final double discount;
  final double total;
  final String? appliedCoupon;
  final ShippingAddress shippingAddress;
  final List<OrderItem> items;
  final OrderTrackingInfo tracking;

  const OrderModel({
    required this.id,
    this.userId,
    required this.createdAt,
    this.updatedAt,
    required this.status,
    required this.stepIndex,
    required this.paymentMethod,
    required this.paymentStatus,
    this.payerAccountName,
    this.transactionId,
    required this.subtotal,
    required this.shippingFee,
    this.deliveryPartnerId,
    required this.discount,
    required this.total,
    this.appliedCoupon,
    required this.shippingAddress,
    required this.items,
    required this.tracking,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawAddr = json['shippingAddress'] is Map<String, dynamic>
        ? json['shippingAddress'] as Map<String, dynamic>
        : (json['customer'] is Map<String, dynamic>
            ? json['customer'] as Map<String, dynamic>
            : <String, dynamic>{});

    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems.whereType<Map<String, dynamic>>().map(OrderItem.fromJson).toList()
        : <OrderItem>[];

    final rawTracking = json['tracking'] is Map<String, dynamic>
        ? json['tracking'] as Map<String, dynamic>
        : <String, dynamic>{};

    return OrderModel(
      id: (json['id'] ?? '').toString(),
      userId: json['userId']?.toString(),
      createdAt: (json['createdAt'] ?? DateTime.now().toIso8601String()).toString(),
      updatedAt: json['updatedAt']?.toString(),
      status: (json['status'] ?? 'Confirmed').toString(),
      stepIndex: (json['stepIndex'] is num) ? (json['stepIndex'] as num).toInt() : 1,
      paymentMethod: (json['paymentMethod'] ?? 'KHQR Bakong').toString(),
      paymentStatus: (json['paymentStatus'] ?? 'Paid').toString(),
      payerAccountName: json['payerAccountName']?.toString(),
      transactionId: json['transactionId']?.toString(),
      subtotal: (json['subtotal'] is num) ? (json['subtotal'] as num).toDouble() : 0.0,
      shippingFee: (json['shippingFee'] is num) ? (json['shippingFee'] as num).toDouble() : 0.0,
      deliveryPartnerId: json['deliveryPartnerId']?.toString(),
      discount: (json['discountAmount'] is num)
          ? (json['discountAmount'] as num).toDouble()
          : ((json['discount'] is num) ? (json['discount'] as num).toDouble() : 0.0),
      total: (json['total'] is num) ? (json['total'] as num).toDouble() : 0.0,
      appliedCoupon: json['appliedCoupon']?.toString(),
      shippingAddress: ShippingAddress.fromJson(rawAddr),
      items: items,
      tracking: OrderTrackingInfo.fromJson(rawTracking),
    );
  }
}
