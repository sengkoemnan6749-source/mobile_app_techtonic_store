import '../models/cart_item.dart';
import '../models/product.dart';
import '../models/user_profile.dart';
import 'api_client.dart';

class AuthService {
  final ApiClient _api;

  const AuthService(this._api);

  Future<void> checkRegistrationEmail(String email) async {
    await _api.post('/auth/check-registration-email', body: {'email': email.trim()});
  }

  Future<UserProfile?> getMe() async {
    final res = await _api.get('/auth/me');
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return UserProfile.fromJson(data);
    }
    return null;
  }

  Future<UserProfile?> updateProfile({
    String? fullName,
    String? phone,
    String? preferredLanguage,
    String? avatar,
  }) async {
    final payload = <String, dynamic>{};
    if (fullName != null) {
      payload['fullName'] = fullName;
      payload['name'] = fullName;
    }
    if (phone != null) payload['phone'] = phone;
    if (preferredLanguage != null) payload['preferredLanguage'] = preferredLanguage;
    if (avatar != null) payload['avatar'] = avatar;

    final res = await _api.put('/auth/profile', body: payload);
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return UserProfile.fromJson(data);
    }
    return null;
  }

  Future<void> syncState({
    List<CartItem>? cart,
    List<ProductModel>? wishlist,
  }) async {
    await _api.put('/auth/state', body: {
      if (cart != null) 'cart': cart.map((c) => c.toJson()).toList(),
      if (wishlist != null)
        'wishlist': wishlist
            .map((w) => {
                  'id': w.id,
                  'name': w.name,
                  'price': w.price,
                  'image': w.image,
                  'category': w.categoryName.isNotEmpty ? w.categoryName : w.category,
                })
            .toList(),
    });
  }

  Future<void> reportAudit(String eventType, [String details = '']) async {
    try {
      await _api.post('/auth/audit', body: {
        'eventType': eventType,
        'details': details,
      });
    } catch (_) {
      // Non-blocking audit telemetry
    }
  }

  Future<TwoFactorStatus> getTwoFactorStatus() async {
    final res = await _api.get('/auth/2fa/status');
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return TwoFactorStatus.fromJson(data);
    }
    throw const ApiException('Unable to verify two-factor status.');
  }

  Future<TwoFactorSetupData> beginTwoFactorSetup() async {
    final res = await _api.post('/auth/2fa/setup/begin', body: {});
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return TwoFactorSetupData.fromJson(data);
    }
    throw const ApiException('Failed to initialize 2FA setup.');
  }

  Future<({String? twoFactorToken, List<String> recoveryCodes})> confirmTwoFactorSetup(
    String totpCode,
  ) async {
    final res = await _api.post('/auth/2fa/setup/confirm', body: {'totpCode': totpCode.trim()});
    final data = res['data'] is Map<String, dynamic>
        ? res['data'] as Map<String, dynamic>
        : <String, dynamic>{};
    final token = data['twoFactorToken']?.toString();
    final codes = data['recoveryCodes'] is List
        ? (data['recoveryCodes'] as List).map((e) => e.toString()).toList()
        : <String>[];
    return (twoFactorToken: token, recoveryCodes: codes);
  }

  Future<String?> verifyTwoFactor({String? totpCode, String? recoveryCode}) async {
    final res = await _api.post('/auth/2fa/verify', body: {
      if (totpCode != null && totpCode.trim().isNotEmpty) 'totpCode': totpCode.trim(),
      if (recoveryCode != null && recoveryCode.trim().isNotEmpty) 'recoveryCode': recoveryCode.trim(),
    });
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return data['twoFactorToken']?.toString();
    }
    return null;
  }

  Future<void> disableTwoFactor({String? totpCode, String? recoveryCode}) async {
    await _api.post('/auth/2fa/disable', body: {
      if (totpCode != null && totpCode.trim().isNotEmpty) 'totpCode': totpCode.trim(),
      if (recoveryCode != null && recoveryCode.trim().isNotEmpty) 'recoveryCode': recoveryCode.trim(),
    });
  }

  Future<List<SavedAddress>> listAddresses() async {
    final res = await _api.get('/addresses');
    final raw = res['data'];
    if (raw is! List) return [];
    return raw.whereType<Map<String, dynamic>>().map(SavedAddress.fromJson).toList();
  }

  Future<SavedAddress?> createAddress(SavedAddress address) async {
    final res = await _api.post('/addresses', body: address.toJson());
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return SavedAddress.fromJson(data);
    }
    return null;
  }

  Future<SavedAddress?> setDefaultAddress(String addressId) async {
    final res = await _api.put('/addresses/${Uri.encodeComponent(addressId)}', body: {
      'isDefault': true,
    });
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return SavedAddress.fromJson(data);
    }
    return null;
  }

  Future<SavedAddress?> updateAddress(String addressId, SavedAddress address) async {
    final payload = address.toJson()..remove('id');
    final res = await _api.put('/addresses/${Uri.encodeComponent(addressId)}', body: payload);
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return SavedAddress.fromJson(data);
    }
    return null;
  }

  Future<void> deleteAddress(String addressId) async {
    await _api.delete('/addresses/${Uri.encodeComponent(addressId)}');
  }
}
