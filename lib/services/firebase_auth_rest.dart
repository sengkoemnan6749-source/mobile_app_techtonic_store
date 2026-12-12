import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';
import 'api_client.dart';

class FirebaseAuthCredentials {
  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final String idToken;
  final String refreshToken;

  const FirebaseAuthCredentials({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
    required this.idToken,
    required this.refreshToken,
  });
}

class FirebaseAuthRestService {
  final http.Client _http;
  final String apiKey;

  FirebaseAuthRestService({
    http.Client? httpClient,
    String? apiKey,
  })  : _http = httpClient ?? http.Client(),
        apiKey = apiKey ?? AppConfig.firebaseApiKey;

  Future<FirebaseAuthCredentials> signInWithEmail(String email, String password) async {
    final json = await _postIdentity(
      'accounts:signInWithPassword',
      {
        'email': email.trim(),
        'password': password,
        'returnSecureToken': true,
      },
    );
    return FirebaseAuthCredentials(
      uid: (json['localId'] ?? '').toString(),
      email: (json['email'] ?? email.trim()).toString(),
      displayName: json['displayName']?.toString(),
      idToken: (json['idToken'] ?? '').toString(),
      refreshToken: (json['refreshToken'] ?? '').toString(),
    );
  }

  Future<FirebaseAuthCredentials> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final json = await _postIdentity(
      'accounts:signUp',
      {
        'email': email.trim().toLowerCase(),
        'password': password,
        'returnSecureToken': true,
      },
    );

    var idToken = (json['idToken'] ?? '').toString();
    var refreshToken = (json['refreshToken'] ?? '').toString();
    final uid = (json['localId'] ?? '').toString();

    if (displayName.trim().isNotEmpty && idToken.isNotEmpty) {
      try {
        final updated = await _postIdentity(
          'accounts:update',
          {
            'idToken': idToken,
            'displayName': displayName.trim(),
            'returnSecureToken': true,
          },
        );
        if (updated['idToken'] != null) {
          idToken = updated['idToken'].toString();
        }
        if (updated['refreshToken'] != null) {
          refreshToken = updated['refreshToken'].toString();
        }
      } catch (_) {
        // Non-fatal if profile name update fails; backend /auth/profile sets name too
      }
    }

    return FirebaseAuthCredentials(
      uid: uid,
      email: (json['email'] ?? email.trim().toLowerCase()).toString(),
      displayName: displayName.trim(),
      idToken: idToken,
      refreshToken: refreshToken,
    );
  }

  Future<FirebaseAuthCredentials> signInWithGoogle({
    required String idToken,
    String? accessToken,
  }) async {
    final postBodyBuffer = StringBuffer()
      ..write('id_token=${Uri.encodeQueryComponent(idToken)}')
      ..write('&providerId=google.com');
    if (accessToken != null && accessToken.isNotEmpty) {
      postBodyBuffer.write('&access_token=${Uri.encodeQueryComponent(accessToken)}');
    }

    final json = await _postIdentity(
      'accounts:signInWithIdp',
      {
        'postBody': postBodyBuffer.toString(),
        'requestUri': 'https://${AppConfig.firebaseAuthDomain}/__/auth/handler',
        'returnIdpCredential': true,
        'returnSecureToken': true,
      },
    );

    return FirebaseAuthCredentials(
      uid: (json['localId'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      displayName: (json['displayName'] ?? json['fullName'])?.toString(),
      photoUrl: json['photoUrl']?.toString(),
      idToken: (json['idToken'] ?? '').toString(),
      refreshToken: (json['refreshToken'] ?? '').toString(),
    );
  }

  Future<void> sendPasswordReset(String email) async {
    await _postIdentity(
      'accounts:sendOobCode',
      {
        'requestType': 'PASSWORD_RESET',
        'email': email.trim(),
      },
    );
  }

  Future<({String idToken, String refreshToken})> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    // Reauthenticate with current password first so token is fresh
    final freshCred = await signInWithEmail(email, currentPassword);
    final updated = await _postIdentity(
      'accounts:update',
      {
        'idToken': freshCred.idToken,
        'password': newPassword,
        'returnSecureToken': true,
      },
    );
    return (
      idToken: (updated['idToken'] ?? freshCred.idToken).toString(),
      refreshToken: (updated['refreshToken'] ?? freshCred.refreshToken).toString(),
    );
  }

  Future<({String idToken, String refreshToken})?> refreshIdToken(String refreshToken) async {
    if (refreshToken.trim().isEmpty) return null;
    final uri = Uri.parse('https://securetoken.googleapis.com/v1/token?key=$apiKey');
    try {
      final res = await _http
          .post(
            uri,
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'grant_type': 'refresh_token',
              'refresh_token': refreshToken.trim(),
            },
          )
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body);
      if (data is! Map<String, dynamic>) return null;
      final newIdToken = data['id_token']?.toString() ?? '';
      final newRefreshToken = data['refresh_token']?.toString() ?? refreshToken;
      if (newIdToken.isEmpty) return null;
      return (idToken: newIdToken, refreshToken: newRefreshToken);
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _postIdentity(
    String action,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse('https://identitytoolkit.googleapis.com/v1/$action?key=$apiKey');
    http.Response res;
    try {
      res = await _http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ApiException('Authentication request timed out.', statusCode: 408, code: 'AUTH_TIMEOUT');
    } catch (e) {
      throw ApiException('Network error during authentication: $e', code: 'NETWORK_ERROR');
    }

    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {}

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final rawMsg = (data['error']?['message'] ?? 'AUTH_FAILED').toString();
      throw ApiException(_friendlyFirebaseError(rawMsg), statusCode: res.statusCode, code: rawMsg);
    }
    return data;
  }

  static String _friendlyFirebaseError(String code) {
    final upper = code.toUpperCase();
    if (upper.contains('INVALID_LOGIN_CREDENTIALS') ||
        upper.contains('INVALID_PASSWORD') ||
        upper.contains('EMAIL_NOT_FOUND')) {
      return 'Invalid email or password. Please check your credentials.';
    }
    if (upper.contains('EMAIL_EXISTS')) {
      return 'An account with this email already exists. Please sign in instead.';
    }
    if (upper.contains('TOO_MANY_ATTEMPTS_TRY_LATER')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    if (upper.contains('WEAK_PASSWORD')) {
      return 'Password is too weak. Please choose a stronger password.';
    }
    if (upper.contains('INVALID_EMAIL')) {
      return 'Please enter a valid email address.';
    }
    if (upper.contains('USER_DISABLED')) {
      return 'This account has been disabled.';
    }
    if (upper.contains('CREDENTIAL_TOO_OLD_LOGIN_AGAIN')) {
      return 'Please sign in again before changing your password.';
    }
    if (upper.contains('OPERATION_NOT_ALLOWED')) {
      return 'Google Sign-In is not enabled yet in Firebase Authentication providers.';
    }
    if (upper.contains('INVALID_IDP_RESPONSE')) {
      return 'Invalid Google Sign-In response. Verify Firebase OAuth client and SHA-1 fingerprint.';
    }
    return code;
  }
}
