class GmailValidationResult {
  final bool valid;
  final String? reasonCode;

  const GmailValidationResult({required this.valid, this.reasonCode});
}

class PasswordEvaluation {
  final bool minLength;
  final bool hasUpper;
  final bool hasLower;
  final bool hasNumber;
  final bool hasSpecial;
  final bool notCommonOrPersonal;
  final bool isValid;

  const PasswordEvaluation({
    required this.minLength,
    required this.hasUpper,
    required this.hasLower,
    required this.hasNumber,
    required this.hasSpecial,
    required this.notCommonOrPersonal,
    required this.isValid,
  });
}

class AppValidators {
  AppValidators._();

  static const Set<String> _commonPasswords = {
    'password',
    'password123',
    '123456',
    '12345678',
    '123456789',
    '1234567890',
    'qwerty',
    'qwerty123',
    'abc123',
    'admin',
    'admin123',
    'welcome',
    'letmein',
    'techtonic',
    'cambodia',
    'iloveyou',
    'passw0rd',
    'p@ssword',
  };

  static const List<String> _bannedSubstrings = [
    'password',
    'passw0rd',
    'p@ssword',
    '123456',
    'qwerty',
    'admin123',
    'letmein',
    'iloveyou',
  ];

  static bool isValidEmail(String email) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim());
  }

  static GmailValidationResult validateRegistrationGmail(String rawEmail) {
    final clean = rawEmail.trim().toLowerCase();
    if (clean.isEmpty || !isValidEmail(clean)) {
      return const GmailValidationResult(valid: false, reasonCode: 'INVALID_FORMAT');
    }
    final parts = clean.split('@');
    if (parts.length != 2) {
      return const GmailValidationResult(valid: false, reasonCode: 'INVALID_FORMAT');
    }
    final localPart = parts[0];
    final domain = parts[1];
    if (domain != 'gmail.com') {
      return const GmailValidationResult(valid: false, reasonCode: 'GMAIL_ONLY');
    }
    if (localPart.contains('+')) {
      return const GmailValidationResult(valid: false, reasonCode: 'ALIAS_NOT_ALLOWED');
    }
    if (!RegExp(r'^[a-z0-9]+(\.[a-z0-9]+)*$').hasMatch(localPart) ||
        localPart.length < 3 ||
        localPart.length > 64) {
      return const GmailValidationResult(valid: false, reasonCode: 'INVALID_GMAIL_LOCAL');
    }
    return const GmailValidationResult(valid: true);
  }

  static bool isValidCambodiaPhone(String rawPhone) {
    final clean = rawPhone.replaceAll(RegExp(r'[\s-]'), '');
    if (clean.isEmpty) return false;
    return RegExp(r'^(\+?855|0)\d{8,9}$').hasMatch(clean);
  }

  static PasswordEvaluation evaluatePassword(
    String password, {
    String email = '',
    String fullName = '',
  }) {
    final lowerPwd = password.toLowerCase();
    final emailLocal = email.split('@').first.trim().toLowerCase();
    final nameTokens = fullName
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 3)
        .toList();

    final minLength = password.length >= 8;
    final hasUpper = RegExp(r'[A-Z]').hasMatch(password);
    final hasLower = RegExp(r'[a-z]').hasMatch(password);
    final hasNumber = RegExp(r'[0-9]').hasMatch(password);
    final hasSpecial = RegExp(r'[^A-Za-z0-9]').hasMatch(password);

    final repeated = password.length >= 6 && RegExp(r'^([a-zA-Z0-9])\1+$').hasMatch(password);
    final containsEmail = emailLocal.length >= 3 && lowerPwd.contains(emailLocal);
    final containsName = nameTokens.any((tok) => lowerPwd.contains(tok));
    final isCommon = _commonPasswords.contains(lowerPwd) ||
        _bannedSubstrings.any((word) => lowerPwd.contains(word));

    final notCommonOrPersonal =
        password.isNotEmpty && !isCommon && !containsEmail && !containsName && !repeated;
    final isValid = minLength && hasUpper && hasLower && hasNumber && hasSpecial && notCommonOrPersonal;

    return PasswordEvaluation(
      minLength: minLength,
      hasUpper: hasUpper,
      hasLower: hasLower,
      hasNumber: hasNumber,
      hasSpecial: hasSpecial,
      notCommonOrPersonal: notCommonOrPersonal,
      isValid: isValid,
    );
  }
}
