import '../models/support_ticket.dart';
import 'api_client.dart';

class SupportService {
  final ApiClient _api;

  const SupportService(this._api);

  Future<bool> checkHealth() async {
    try {
      final res = await _api.get('/health');
      return res['status'] == 'online' || res['status'] == 'degraded';
    } catch (_) {
      return false;
    }
  }

  Future<SupportTicket> submitTicket({
    required String name,
    required String contact,
    required String topic,
    String orderCode = '',
    required String message,
  }) async {
    final res = await _api.post('/support/tickets', body: {
      'name': name.trim(),
      'contact': contact.trim(),
      'topic': topic.trim(),
      if (orderCode.trim().isNotEmpty) 'orderCode': orderCode.trim(),
      'message': message.trim(),
    });
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return SupportTicket.fromJson(data);
    }
    throw const ApiException('Unable to submit support ticket.');
  }
}
