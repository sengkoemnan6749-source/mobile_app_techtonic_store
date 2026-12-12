import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../models/support_ticket.dart';
import '../../state/app_state.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _nameCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _orderCodeCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  String _topic = 'order';
  bool _submitting = false;
  SupportTicket? _submitted;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = context.read<StoreState>().user;
    if (user != null) {
      _nameCtrl.text = user.fullName;
      _contactCtrl.text = user.email;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _contactCtrl.dispose();
    _orderCodeCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(StoreState store) async {
    setState(() => _error = null);
    if (_nameCtrl.text.trim().length < 2) {
      setState(() => _error = 'Please enter your name.');
      return;
    }
    if (_contactCtrl.text.trim().length < 3) {
      setState(() => _error = 'Please enter Telegram (@username) or email.');
      return;
    }
    if (_messageCtrl.text.trim().length < 5) {
      setState(() => _error = 'Please describe how we can help.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final ticket = await store.supportService.submitTicket(
        name: _nameCtrl.text,
        contact: _contactCtrl.text,
        topic: _topic,
        orderCode: _topic == 'order' ? _orderCodeCtrl.text : '',
        message: _messageCtrl.text,
      );
      if (mounted) {
        setState(() {
          _submitted = ticket;
          _messageCtrl.clear();
          _orderCodeCtrl.clear();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppI18n.t(lang, 'TechTonic Support', 'មជ្ឈមណ្ឌលជំនួយ')),
      ),
      body: AppResponsive.constrainedBody(
        maxWidth: 820,
        child: ListView(
          padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.slate900,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(Icons.support_agent_rounded, color: AppColors.limeBadge, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppI18n.t(lang, 'Phnom Penh Support Desk', 'ក្រុមការងារជំនួយភ្នំពេញ'),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                      const Text(
                        '8:00 AM - 9:00 PM · Telegram & Email',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: AppColors.slate800,
                    side: const BorderSide(color: Colors.white24),
                  ),
                  onPressed: () {
                    launchUrl(Uri.parse(AppConfig.telegramSupportUrl), mode: LaunchMode.externalApplication);
                  },
                  child: const Text('Telegram'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (_submitted != null)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 48),
                  const SizedBox(height: 10),
                  Text(
                    AppI18n.t(lang, 'Ticket Received!', 'បានទទួលសំណួររបស់អ្នក!'),
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'ID: ${_submitted!.id}',
                    style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () => setState(() => _submitted = null),
                    child: Text(AppI18n.t(lang, 'Send Another Message', 'ផ្ញើសំណួរផ្សេងទៀត')),
                  ),
                ],
              ),
            )
          else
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
                  if (_error != null) ...[
                    Text(_error!, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700, fontSize: 12)),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(labelText: AppI18n.t(lang, 'Your Name *', 'ឈ្មោះ *')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _contactCtrl,
                    decoration: InputDecoration(
                      labelText: AppI18n.t(lang, 'Telegram / Email *', 'Telegram / អ៊ីមែល *'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _topic,
                    decoration: InputDecoration(labelText: AppI18n.t(lang, 'Topic', 'ប្រធានបទ')),
                    items: [
                      DropdownMenuItem(value: 'order', child: Text(AppI18n.t(lang, 'Order & Delivery', 'ការកុម្ម៉ង់ & ដឹកជញ្ជូន'))),
                      DropdownMenuItem(value: 'warranty', child: Text(AppI18n.t(lang, 'Warranty Claim', 'ការធានា'))),
                      DropdownMenuItem(value: 'product', child: Text(AppI18n.t(lang, 'Product Advice', 'សួរព័ត៌មានទំនិញ'))),
                      DropdownMenuItem(value: 'payment', child: Text(AppI18n.t(lang, 'Payment / KHQR', 'ការទូទាត់ KHQR'))),
                      DropdownMenuItem(value: 'other', child: Text(AppI18n.t(lang, 'Other', 'ផ្សេងៗ'))),
                    ],
                    onChanged: (v) => setState(() => _topic = v ?? 'order'),
                  ),
                  if (_topic == 'order') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _orderCodeCtrl,
                      decoration: InputDecoration(
                        labelText: AppI18n.t(lang, 'Order ID (optional)', 'លេខកូដកុម្ម៉ង់ (ស្រេចចិត្ត)'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: _messageCtrl,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: AppI18n.t(lang, 'Message *', 'សារ *'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submitting ? null : () => _submit(store),
                      child: Text(
                        _submitting
                            ? AppI18n.t(lang, 'Sending...', 'កំពុងផ្ញើ...')
                            : AppI18n.t(lang, 'Send Message', 'ផ្ញើទៅផ្នែកជំនួយ'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
        ),
      ),
    );
  }
}
