import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/validators.dart';
import '../../state/app_state.dart';
import '../../widgets/language_flag_pill.dart';

class AuthScreen extends StatefulWidget {
  final bool initialSignUp;

  const AuthScreen({super.key, this.initialSignUp = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const Color _btnBlue = Color(0xFF2563EB);
  static const Color _cardBorder = Color(0xFFE8EDF5);
  static const Color _inputBg = Color(0xFFF8FAFC);
  static const Color _passwordTintBg = Color(0xFFEFF4FF);

  late bool _isSignUp;
  final _signInEmailCtrl = TextEditingController();
  final _signInPasswordCtrl = TextEditingController();

  final _nameCtrl = TextEditingController();
  final _signUpEmailCtrl = TextEditingController();
  final _signUpPasswordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  final _totpCtrl = TextEditingController();
  final _recoveryCtrl = TextEditingController();
  bool _useRecoveryCode = false;

  bool _rememberMe = true;
  bool _hideSignInPassword = true;
  bool _hideSignUpPassword = true;
  bool _hideConfirmPassword = true;
  bool _agreed = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.initialSignUp;
  }

  @override
  void dispose() {
    _signInEmailCtrl.dispose();
    _signInPasswordCtrl.dispose();
    _nameCtrl.dispose();
    _signUpEmailCtrl.dispose();
    _signUpPasswordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    _totpCtrl.dispose();
    _recoveryCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitSignIn(StoreState store) async {
    setState(() => _error = null);
    final email = _signInEmailCtrl.text.trim();
    final pwd = _signInPasswordCtrl.text;
    if (email.isEmpty || pwd.isEmpty) {
      setState(() => _error = 'Email and password are required.');
      return;
    }

    final res = await store.loginWithEmail(email, pwd);
    if (!mounted) return;
    if (res.success) {
      Navigator.of(context).pop(true);
    } else if (!res.requires2fa) {
      setState(() => _error = res.message ?? 'Sign in failed.');
    }
  }

  Future<void> _submitSignUp(StoreState store) async {
    setState(() => _error = null);
    if (!_agreed) {
      setState(() => _error = 'Please accept the Terms of Service.');
      return;
    }
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Full name is required.');
      return;
    }
    if (_signUpPasswordCtrl.text != _confirmPasswordCtrl.text) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }

    final res = await store.registerWithEmail(
      fullName: _nameCtrl.text.trim(),
      email: _signUpEmailCtrl.text.trim(),
      password: _signUpPasswordCtrl.text,
      phone: '',
    );
    if (!mounted) return;
    if (res.success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = res.message ?? 'Registration failed.');
    }
  }

  Future<void> _submit2fa(StoreState store) async {
    setState(() => _error = null);
    final res = await store.completeTwoFactorLogin(
      totpCode: _useRecoveryCode ? null : _totpCtrl.text.trim(),
      recoveryCode: _useRecoveryCode ? _recoveryCtrl.text.trim() : null,
    );
    if (!mounted) return;
    if (res.success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = res.message ?? 'Invalid verification code.');
    }
  }

  Future<void> _sendPasswordReset(StoreState store) async {
    final email = _signInEmailCtrl.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Enter your email address first to receive a reset link.');
      return;
    }
    try {
      await store.firebaseAuth.sendPasswordReset(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset email sent to $email')),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _handleGoogleSignIn(StoreState store) async {
    setState(() => _error = null);
    final res = await store.loginWithGoogle();
    if (!mounted) return;
    if (res.success) {
      Navigator.of(context).pop(true);
    } else if (!res.cancelled && !res.requires2fa) {
      setState(() => _error = res.message ?? 'Google sign-in failed.');
    }
  }

  void _switchMode(bool signUp) {
    if (_isSignUp == signUp) return;
    setState(() {
      _isSignUp = signUp;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final pending2fa = store.pending2faEmail;
    final pwEval = AppValidators.evaluatePassword(
      _signUpPasswordCtrl.text,
      email: _signUpEmailCtrl.text,
      fullName: _nameCtrl.text,
    );

    final cardTitle = pending2fa != null
        ? AppI18n.t(lang, 'Two-step verification', 'ផ្ទៀងផ្ទាត់ 2-Step Verification')
        : (_isSignUp
            ? AppI18n.t(lang, 'Create an account', 'បង្កើតគណនី TechTonic ថ្មី')
            : AppI18n.t(lang, 'Welcome back', 'ស្វាគមន៍ការត្រឡប់មកវិញ'));

    final cardSubtitle = pending2fa != null
        ? AppI18n.t(
            lang,
            'Enter the 6-digit code from Google Authenticator to finish signing in.',
            'សូមបញ្ចូលកូដ ៦ ខ្ទង់ពី Google Authenticator ដើម្បីបន្ត។',
          )
        : (_isSignUp
            ? AppI18n.t(
                lang,
                'Enter your details below to get started.',
                'បញ្ចូលព័ត៌មានខាងក្រោមដើម្បីបង្កើតគណនី។',
              )
            : AppI18n.t(
                lang,
                'Enter your email and password to access your account.',
                'សូមបញ្ចូលអ៊ីមែល និងពាក្យសម្ងាត់របស់អ្នកដើម្បីបន្ត។',
              ));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6FA),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              children: [
                // Minimal Clean Top Navigation Bar
                AppResponsive.constrainedBody(
                  maxWidth: 460,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: AppI18n.t(lang, 'Back', 'ត្រឡប់ក្រោយ'),
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.slate900,
                          ),
                        ),
                        const Spacer(),
                        const LanguageFlagPill(darkSurface: false),
                      ],
                    ),
                  ),
                ),

                // Centered White Auth Card Matching Web AuthPortal
                AppResponsive.constrainedBody(
                  maxWidth: 460,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final cardPad = constraints.maxWidth >= 400 ? 24.0 : 18.0;
                        return Container(
                          padding: EdgeInsets.fromLTRB(cardPad, 22, cardPad, 24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: _cardBorder),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0D0F172A),
                                blurRadius: 24,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (pending2fa == null) ...[
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  margin: const EdgeInsets.only(bottom: 22),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: _ModeTab(
                                          label: AppI18n.t(lang, 'Sign In', 'ចូលគណនី'),
                                          selected: !_isSignUp,
                                          onTap: () => _switchMode(false),
                                        ),
                                      ),
                                      Expanded(
                                        child: _ModeTab(
                                          label: AppI18n.t(lang, 'Create Account', 'បង្កើតគណនី'),
                                          selected: _isSignUp,
                                          onTap: () => _switchMode(true),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              Text(
                                cardTitle,
                                style: const TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.slate950,
                                  letterSpacing: -0.4,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                cardSubtitle,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.slate500,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 20),

                              if (_error != null)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.dangerLight,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppColors.danger.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.error_outline_rounded,
                                        color: AppColors.danger,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _error!,
                                          style: const TextStyle(
                                            color: AppColors.danger,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              if (pending2fa != null)
                                _buildTwoFactorForm(store, lang, pending2fa)
                              else if (!_isSignUp)
                                _buildSignInForm(store, lang)
                              else
                                _buildSignUpForm(store, lang, pwEval),

                              if (pending2fa == null) ...[
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Divider(
                                        color: Color(0xFFE2E8F0),
                                        thickness: 1,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      child: Text(
                                        AppI18n.t(lang, 'OR CONTINUE WITH', 'ឬចូលតាមរយៈ'),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.7,
                                          color: AppColors.slate400,
                                        ),
                                      ),
                                    ),
                                    const Expanded(
                                      child: Divider(
                                        color: Color(0xFFE2E8F0),
                                        thickness: 1,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                _GoogleContinueButton(
                                  label: AppI18n.t(
                                    lang,
                                    'Continue with Google',
                                    'បន្តជាមួយ Google',
                                  ),
                                  onTap: store.authLoading
                                      ? null
                                      : () => _handleGoogleSignIn(store),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTwoFactorForm(StoreState store, String lang, String pending2fa) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: _passwordTintBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _btnBlue.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.security_rounded, color: _btnBlue, size: 19),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppI18n.t(
                        lang,
                        'Two-Factor Verification Required',
                        'តម្រូវឱ្យផ្ទៀងផ្ទាត់ 2FA',
                      ),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.slate900,
                      ),
                    ),
                    Text(
                      pending2fa,
                      style: const TextStyle(fontSize: 12, color: AppColors.slate600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _LabeledField(
          label: _useRecoveryCode
              ? AppI18n.t(lang, 'Backup Recovery Code', 'កូដសង្គ្រោះបម្រុង')
              : AppI18n.t(lang, '6-digit Authenticator Code', 'កូដ ៦ ខ្ទង់'),
          trailing: TextButton(
            onPressed: () => setState(() => _useRecoveryCode = !_useRecoveryCode),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              _useRecoveryCode
                  ? AppI18n.t(lang, 'Use Authenticator', 'ប្រើកូដ ៦ ខ្ទង់')
                  : AppI18n.t(lang, 'Use backup code', 'ប្រើកូដបម្រុង'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _btnBlue,
              ),
            ),
          ),
          child: !_useRecoveryCode
              ? _authTextField(
                  controller: _totpCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  hintText: '000000',
                  prefixIcon: Icons.pin_outlined,
                )
              : _authTextField(
                  controller: _recoveryCtrl,
                  textCapitalization: TextCapitalization.characters,
                  hintText: 'TTU-XXXX-XXXX',
                  prefixIcon: Icons.vpn_key_outlined,
                ),
        ),
        const SizedBox(height: 18),
        _PrimarySubmitButton(
          loading: store.authLoading,
          label: store.authLoading
              ? AppI18n.t(lang, 'Verifying...', 'កំពុងផ្ទៀងផ្ទាត់...')
              : AppI18n.t(lang, 'Verify & Sign In', 'ផ្ទៀងផ្ទាត់ និងចូល'),
          onPressed: store.authLoading ? null : () => _submit2fa(store),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => store.logout(),
          child: Text(AppI18n.t(lang, 'Use a different account', 'ប្រើគណនីផ្សេងទៀត')),
        ),
      ],
    );
  }

  Widget _buildSignInForm(StoreState store, String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LabeledField(
          label: AppI18n.t(lang, 'Email Address', 'អាសយដ្ឋានអ៊ីមែល'),
          child: _authTextField(
            controller: _signInEmailCtrl,
            keyboardType: TextInputType.emailAddress,
            hintText: 'you@example.com',
            prefixIcon: Icons.mail_outline_rounded,
          ),
        ),
        const SizedBox(height: 14),
        _LabeledField(
          label: AppI18n.t(lang, 'Password', 'ពាក្យសម្ងាត់'),
          trailing: TextButton(
            onPressed: store.authLoading ? null : () => _sendPasswordReset(store),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              AppI18n.t(lang, 'Forgot password?', 'ភ្លេចពាក្យសម្ងាត់?'),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _btnBlue,
              ),
            ),
          ),
          child: _authTextField(
            controller: _signInPasswordCtrl,
            obscureText: _hideSignInPassword,
            fillColor: _passwordTintBg,
            hintText: '••••••',
            prefixIcon: Icons.lock_outline_rounded,
            suffixIcon: IconButton(
              onPressed: () => setState(() => _hideSignInPassword = !_hideSignInPassword),
              icon: Icon(
                _hideSignInPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 18,
                color: AppColors.slate400,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => setState(() => _rememberMe = !_rememberMe),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Checkbox(
                    value: _rememberMe,
                    activeColor: _btnBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.4),
                    onChanged: (v) => setState(() => _rememberMe = v == true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppI18n.t(
                      lang,
                      'Remember me on this device',
                      'ចងចាំខ្ញុំនៅលើឧបករណ៍នេះ',
                    ),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.slate600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _PrimarySubmitButton(
          loading: store.authLoading,
          label: AppI18n.t(lang, 'Sign In', 'ចូលគណនី'),
          onPressed: store.authLoading ? null : () => _submitSignIn(store),
        ),
      ],
    );
  }

  Widget _buildSignUpForm(StoreState store, String lang, PasswordEvaluation pwEval) {
    final passwordField = _LabeledField(
      label: AppI18n.t(lang, 'Password', 'ពាក្យសម្ងាត់'),
      child: _authTextField(
        controller: _signUpPasswordCtrl,
        obscureText: _hideSignUpPassword,
        fillColor: _passwordTintBg,
        compact: true,
        onChanged: (_) => setState(() {}),
        hintText: '••••••',
        prefixIcon: Icons.lock_outline_rounded,
        suffixIcon: IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => setState(() => _hideSignUpPassword = !_hideSignUpPassword),
          icon: Icon(
            _hideSignUpPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 18,
            color: AppColors.slate400,
          ),
        ),
      ),
    );

    final confirmField = _LabeledField(
      label: AppI18n.t(lang, 'Confirm Password', 'បញ្ជាក់ពាក្យសម្ងាត់'),
      child: _authTextField(
        controller: _confirmPasswordCtrl,
        obscureText: _hideConfirmPassword,
        compact: true,
        hintText: AppI18n.t(lang, 'repeat password', 'បញ្ជាក់ឡើងវិញ'),
        prefixIcon: Icons.lock_outline_rounded,
        suffixIcon: IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => setState(() => _hideConfirmPassword = !_hideConfirmPassword),
          icon: Icon(
            _hideConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 18,
            color: AppColors.slate400,
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LabeledField(
          label: AppI18n.t(lang, 'Full Name', 'ឈ្មោះពេញ'),
          child: _authTextField(
            controller: _nameCtrl,
            onChanged: (_) => setState(() {}),
            hintText: AppI18n.t(lang, 'e.g. Sara Meng', 'ឧ. សុខ តារា'),
            prefixIcon: Icons.person_outline_rounded,
          ),
        ),
        const SizedBox(height: 14),
        _LabeledField(
          label: AppI18n.t(lang, 'Email Address', 'អាសយដ្ឋានអ៊ីមែល'),
          child: _authTextField(
            controller: _signUpEmailCtrl,
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) => setState(() {}),
            hintText: 'you@gmail.com',
            prefixIcon: Icons.mail_outline_rounded,
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 300) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: passwordField),
                  const SizedBox(width: 10),
                  Expanded(child: confirmField),
                ],
              );
            }
            return Column(
              children: [
                passwordField,
                const SizedBox(height: 14),
                confirmField,
              ],
            );
          },
        ),
        if (_signUpPasswordCtrl.text.isNotEmpty) ...[
          const SizedBox(height: 10),
          _PasswordStrengthBar(
            password: _signUpPasswordCtrl.text,
            pwEval: pwEval,
            lang: lang,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _RuleChip('8+ chars', pwEval.minLength),
              _RuleChip('A-Z', pwEval.hasUpper),
              _RuleChip('a-z', pwEval.hasLower),
              _RuleChip('0-9', pwEval.hasNumber),
              _RuleChip('Symbol', pwEval.hasSpecial),
            ],
          ),
        ],
        const SizedBox(height: 14),
        InkWell(
          onTap: () => setState(() => _agreed = !_agreed),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Checkbox(
                    value: _agreed,
                    activeColor: _btnBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.4),
                    onChanged: (v) => setState(() => _agreed = v == true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.slate600,
                      ),
                      children: store.isKhmer
                          ? const [
                              TextSpan(text: 'ខ្ញុំយល់ព្រមលើ '),
                              TextSpan(
                                text: 'លក្ខខណ្ឌប្រើប្រាស់',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.slate900,
                                ),
                              ),
                              TextSpan(text: ' និង '),
                              TextSpan(
                                text: 'គោលការណ៍ឯកជនភាព',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.slate900,
                                ),
                              ),
                            ]
                          : const [
                              TextSpan(text: 'I agree to the '),
                              TextSpan(
                                text: 'Terms of Service',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.slate900,
                                ),
                              ),
                              TextSpan(text: ' and '),
                              TextSpan(
                                text: 'Privacy Policy',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.slate900,
                                ),
                              ),
                            ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _PrimarySubmitButton(
          loading: store.authLoading,
          label: AppI18n.t(lang, 'Create Account', 'បង្កើតគណនី'),
          onPressed: store.authLoading ? null : () => _submitSignUp(store),
        ),
      ],
    );
  }

  Widget _authTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    Color fillColor = _inputBg,
    bool compact = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool obscureText = false,
    int? maxLength,
    ValueChanged<String>? onChanged,
    Widget? suffixIcon,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      obscureText: obscureText,
      maxLength: maxLength,
      onChanged: onChanged,
      style: TextStyle(
        fontSize: compact ? 13.5 : 14,
        fontWeight: FontWeight.w600,
        color: AppColors.slate900,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          color: AppColors.slate400,
          fontWeight: FontWeight.w400,
          fontSize: compact ? 13 : 14,
        ),
        filled: true,
        fillColor: fillColor,
        counterText: '',
        isDense: compact,
        contentPadding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 12,
          vertical: compact ? 13 : 14,
        ),
        prefixIcon: Icon(
          prefixIcon,
          size: compact ? 17 : 18,
          color: AppColors.slate400,
        ),
        prefixIconConstraints: BoxConstraints(
          minWidth: compact ? 34 : 40,
          maxWidth: compact ? 36 : 44,
        ),
        suffixIcon: suffixIcon,
        suffixIconConstraints: compact
            ? const BoxConstraints(minWidth: 34, maxWidth: 36)
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _btnBlue, width: 1.5),
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final Widget? trailing;
  final Widget child;

  const _LabeledField({
    required this.label,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate800,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x120F172A),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? AppColors.slate950 : AppColors.slate500,
          ),
        ),
      ),
    );
  }
}

class _PrimarySubmitButton extends StatelessWidget {
  final bool loading;
  final String label;
  final VoidCallback? onPressed;

  const _PrimarySubmitButton({
    required this.loading,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: onPressed == null
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2563EB),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 17),
                ],
              ),
      ),
    );
  }
}

class _GoogleContinueButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _GoogleContinueButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const _GoogleLogoMark(size: 19),
              const SizedBox(width: 11),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slate800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoogleLogoMark extends StatelessWidget {
  final double size;

  const _GoogleLogoMark({this.size = 20});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = size.width * 0.21;
    final radius = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    const deg = 3.141592653589793 / 180.0;
    canvas.drawArc(rect, -142 * deg, 102 * deg, false, arcPaint(const Color(0xFFEA4335)));
    canvas.drawArc(rect, 142 * deg, 76 * deg, false, arcPaint(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, 40 * deg, 102 * deg, false, arcPaint(const Color(0xFF34A853)));
    canvas.drawArc(rect, -10 * deg, 50 * deg, false, arcPaint(const Color(0xFF4285F4)));

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTRB(
        center.dx,
        center.dy - stroke * 0.48,
        size.width - stroke * 0.05,
        center.dy + stroke * 0.48,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PasswordStrengthBar extends StatelessWidget {
  final String password;
  final PasswordEvaluation pwEval;
  final String lang;

  const _PasswordStrengthBar({
    required this.password,
    required this.pwEval,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    int score = 0;
    if (pwEval.minLength) score++;
    if (pwEval.hasUpper && pwEval.hasLower) score++;
    if (pwEval.hasNumber) score++;
    if (pwEval.hasSpecial && pwEval.notCommonOrPersonal) score++;

    final Color barColor;
    final String label;
    if (score <= 1) {
      barColor = AppColors.danger;
      label = AppI18n.t(lang, 'Weak', 'ខ្សោយ');
    } else if (score == 2) {
      barColor = AppColors.warning;
      label = AppI18n.t(lang, 'Fair', 'មធ្យម');
    } else if (score == 3) {
      barColor = const Color(0xFF2563EB);
      label = AppI18n.t(lang, 'Good', 'ល្អ');
    } else {
      barColor = AppColors.success;
      label = AppI18n.t(lang, 'Strong', 'រឹងមាំ');
    }

    return Row(
      children: [
        Expanded(
          child: Row(
            children: List.generate(4, (idx) {
              final filled = idx < score;
              return Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: idx == 3 ? 0 : 5),
                  decoration: BoxDecoration(
                    color: filled ? barColor : AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: barColor,
          ),
        ),
      ],
    );
  }
}

class _RuleChip extends StatelessWidget {
  final String label;
  final bool passed;

  const _RuleChip(this.label, this.passed);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: passed ? AppColors.successLight : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: passed ? AppColors.success.withValues(alpha: 0.25) : Colors.transparent,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (passed) ...[
            const Icon(Icons.check_circle_rounded, size: 12, color: AppColors.success),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: passed ? AppColors.success : AppColors.slate500,
            ),
          ),
        ],
      ),
    );
  }
}
