class SupportTicket {
  final String id;
  final String name;
  final String contact;
  final String topic;
  final String orderCode;
  final String message;
  final String status;
  final String createdAt;

  const SupportTicket({
    required this.id,
    required this.name,
    required this.contact,
    required this.topic,
    required this.orderCode,
    required this.message,
    required this.status,
    required this.createdAt,
  });

  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    return SupportTicket(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      contact: (json['contact'] ?? '').toString(),
      topic: (json['topic'] ?? 'other').toString(),
      orderCode: (json['orderCode'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      status: (json['status'] ?? 'open').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}
