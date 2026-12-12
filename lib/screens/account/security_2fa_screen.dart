import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/validators.dart';
import '../../models/user_profile.dart';
import '../../state/app_state.dart';

class Security2faScreen extends StatefulWidget {
  const Security2faScreen({super.key});

  @override
  State<Security2faScreen> createState() => _Security2faScreenState();
}

class _Security2faScreenState extends State<Security2faScreen> {
  final _currentPwCtrl = TextEditingController();
  final _newPwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();
  final _totpCtrl = TextEditingController();
  final _disableCodeCtrl = TextEditingController();

  bool _loading2fa = true;
  bool _twoFaEnabled = false;
  TwoFactorSetupData? _setupData;
  List<String>? _recoveryCodes;
  bool _busy = false;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    _load2faStatus();
  }

  @override
  void dispose() {
    _currentPwCtrl.dispose();
    _newPwCtrl.dispose();
    _confirmPwCtrl.dispose();
    _totpCtrl.dispose();
    _disableCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _load2faStatus() async {
    try {
      final res = await context.read<StoreState>().authService.getTwoFactorStatus();
      if (mounted) setState(() => _twoFaEnabled = res.enabled);
    } catch (_) {
      // Ignore error
    } finally {
      if (mounted) setState(() => _loading2fa = false);
    }
  }

  Future<void> _changePassword(StoreState store) async {
    if (_newPwCtrl.text != _confirmPwCtrl.text) {
      setState(() => _statusMsg = 'New passwords do not match.');
      return;
    }
    final eval = AppValidators.evaluatePassword(
      _newPwCtrl.text,
      email: store.user?.email ?? '',
      fullName: store.user?.fullName ?? '',
    );
    if (!eval.isValid) {
      setState(() => _statusMsg = 'Password must be 8+ chars with upper, lower, number, and symbol.');
      return;
    }

    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      await store.changePassword(
        currentPassword: _currentPwCtrl.text,
        newPassword: _newPwCtrl.text,
      );
      _currentPwCtrl.clear();
      _newPwCtrl.clear();
      _confirmPwCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password updated successfully!')),
        );
      }
    } catch (e) {
      setState(() => _statusMsg = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _begin2faSetup(StoreState store) async {
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      final setup = await store.authService.beginTwoFactorSetup();
      if (mounted) setState(() => _setupData = setup);
    } catch (e) {
      setState(() => _statusMsg = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm2faSetup(StoreState store) async {
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      final res = await store.authService.confirmTwoFactorSetup(_totpCtrl.text);
      await store.setStored2faToken(res.twoFactorToken);
      if (mounted) {
        setState(() {
          _twoFaEnabled = true;
          _setupData = null;
          _recoveryCodes = res.recoveryCodes;
          _totpCtrl.clear();
        });
      }
    } catch (e) {
      setState(() => _statusMsg = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disable2fa(StoreState store) async {
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      await store.authService.disableTwoFactor(totpCode: _disableCodeCtrl.text);
      await store.setStored2faToken(null);
      if (mounted) {
        setState(() {
          _twoFaEnabled = false;
          _disableCodeCtrl.clear();
          _recoveryCodes = null;
        });
      }
    } catch (e) {
      setState(() => _statusMsg = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppI18n.t(lang, 'Password & 2FA Security', 'សុវត្ថិភាព & 2FA')),
      ),
      body: AppResponsive.constrainedBody(
        maxWidth: 760,
        child: ListView(
          padding: const EdgeInsets.all(16),
        children: [
          if (_statusMsg != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_statusMsg!, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700, fontSize: 12)),
            ),

          // Password Change Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppI18n.t(lang, 'Change Password', 'ផ្លាស់ប្តូរពាក្យសម្ងាត់'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _currentPwCtrl,
                  obscureText: true,
                  decoration: InputDecoration(labelText: AppI18n.t(lang, 'Current Password', 'ពាក្យសម្ងាត់បច្ចុប្បន្ន')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _newPwCtrl,
                  obscureText: true,
                  decoration: InputDecoration(labelText: AppI18n.t(lang, 'New Password', 'ពាក្យសម្ងាត់ថ្មី')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _confirmPwCtrl,
                  obscureText: true,
                  decoration: InputDecoration(labelText: AppI18n.t(lang, 'Confirm New Password', 'បញ្ជាក់ពាក្យសម្ងាត់ថ្មី')),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _busy ? null : () => _changePassword(store),
                    child: Text(AppI18n.t(lang, 'Update Password', 'ធ្វើបច្ចុប្បន្នភាពពាក្យសម្ងាត់')),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 2FA Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: _loading2fa
                ? const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.security_rounded, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              AppI18n.t(lang, 'Two-Factor Authentication (TOTP)', 'ការផ្ទៀងផ្ទាត់ 2 ជំហាន (2FA)'),
                              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _twoFaEnabled ? AppColors.successLight : AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _twoFaEnabled ? 'ENABLED' : 'OFF',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: _twoFaEnabled ? AppColors.success : AppColors.slate600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_recoveryCodes != null && _recoveryCodes!.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.warningLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Save your one-time recovery codes:',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: _recoveryCodes!
                                    .map((c) => Chip(label: Text(c, style: const TextStyle(fontFamily: 'monospace'))))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (!_twoFaEnabled && _setupData == null)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _busy ? null : () => _begin2faSetup(store),
                            child: Text(AppI18n.t(lang, 'Enable 2FA Authenticator', 'បើកដំណើរការ 2FA')),
                          ),
                        )
                      else if (_setupData != null) ...[
                        Center(
                          child: QrImageView(
                            data: _setupData!.otpauthUrl,
                            size: 180,
                            backgroundColor: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: SelectableText(
                                'Secret: ${_setupData!.secret}',
                                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: _setupData!.secret));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Copied 2FA secret')),
                                );
                              },
                              icon: const Icon(Icons.copy_rounded, size: 17),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _totpCtrl,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: AppI18n.t(lang, 'Enter 6-digit code', 'បញ្ចូលកូដ ៦ ខ្ទង់'),
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _busy ? null : () => _confirm2faSetup(store),
                            child: Text(AppI18n.t(lang, 'Confirm & Activate 2FA', 'បញ្ជាក់ និងបើក 2FA')),
                          ),
                        ),
                      ] else ...[
                        TextField(
                          controller: _disableCodeCtrl,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: AppI18n.t(lang, '6-digit code to disable 2FA', 'កូដ ៦ ខ្ទង់ដើម្បីបិទ 2FA'),
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _busy ? null : () => _disable2fa(store),
                            child: Text(
                              AppI18n.t(lang, 'Disable 2FA', 'បិទ 2FA'),
                              style: const TextStyle(color: AppColors.danger),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
        ),
      ),
    );
  }
}
