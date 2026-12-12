import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../models/user_profile.dart';
import '../../state/app_state.dart';

class AddressesScreen extends StatefulWidget {
  const AddressesScreen({super.key});

  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  Future<void> _openAddModal(StoreState store) async {
    final lang = store.language;
    final nameCtrl = TextEditingController(text: store.user?.fullName ?? '');
    final phoneCtrl = TextEditingController(text: store.user?.phone ?? '');
    final addressCtrl = TextEditingController();
    final cityCtrl = TextEditingController(text: 'Phnom Penh');
    final provinceCtrl = TextEditingController(text: 'Phnom Penh');
    var label = 'Home';
    var isDefault = false;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppI18n.t(lang, 'Add Delivery Address', 'បន្ថែមអាសយដ្ឋានថ្មី'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: ['Home', 'Work / Studio'].map((opt) {
                        return ChoiceChip(
                          label: Text(opt),
                          selected: label == opt,
                          onSelected: (_) => setSheet(() => label = opt),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(labelText: AppI18n.t(lang, 'Full Name *', 'ឈ្មោះពេញ *')),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(labelText: AppI18n.t(lang, 'Phone *', 'ទូរស័ព្ទ *')),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: addressCtrl,
                      decoration: InputDecoration(labelText: AppI18n.t(lang, 'Street Address *', 'អាសយដ្ឋានផ្លូវ *')),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: cityCtrl,
                            decoration: InputDecoration(labelText: AppI18n.t(lang, 'City / Khan *', 'ក្រុង / ខណ្ឌ *')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: provinceCtrl,
                            decoration: InputDecoration(labelText: AppI18n.t(lang, 'Province *', 'ខេត្ត / រាជធានី *')),
                          ),
                        ),
                      ],
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(AppI18n.t(lang, 'Set as default address', 'កំណត់ជាលំនាំដើម')),
                      value: isDefault,
                      onChanged: (v) => setSheet(() => isDefault = v == true),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: saving
                            ? null
                            : () async {
                                if (nameCtrl.text.trim().isEmpty ||
                                    phoneCtrl.text.trim().isEmpty ||
                                    addressCtrl.text.trim().isEmpty) {
                                  return;
                                }
                                setSheet(() => saving = true);
                                try {
                                  await store.saveNewAddress(
                                    SavedAddress(
                                      id: '',
                                      title: label,
                                      isDefault: isDefault,
                                      fullName: nameCtrl.text.trim(),
                                      phone: phoneCtrl.text.trim(),
                                      address: addressCtrl.text.trim(),
                                      city: cityCtrl.text.trim(),
                                      province: provinceCtrl.text.trim(),
                                      postalCode: '12000',
                                    ),
                                  );
                                  if (ctx.mounted) Navigator.of(ctx).pop();
                                } catch (e) {
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(content: Text(e.toString())),
                                    );
                                  }
                                } finally {
                                  if (ctx.mounted) setSheet(() => saving = false);
                                }
                              },
                        child: Text(saving
                            ? AppI18n.t(lang, 'Saving...', 'កំពុងរក្សាទុក...')
                            : AppI18n.t(lang, 'Save Address', 'រក្សាទុកអាសយដ្ឋាន')),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final addresses = store.user?.savedAddresses ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(AppI18n.t(lang, 'Saved Addresses', 'អាសយដ្ឋានដឹកជញ្ជូន')),
        actions: [
          IconButton(
            onPressed: () => _openAddModal(store),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: AppResponsive.constrainedBody(
        maxWidth: 820,
        child: addresses.isEmpty
            ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_off_outlined, size: 48, color: AppColors.slate400),
                  const SizedBox(height: 10),
                  Text(AppI18n.t(lang, 'No saved addresses yet', 'មិនទាន់មានអាសយដ្ឋានទេ')),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => _openAddModal(store),
                    child: Text(AppI18n.t(lang, 'Add New Address', 'បន្ថែមអាសយដ្ឋាន')),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: addresses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, idx) {
                final addr = addresses[idx];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: addr.isDefault ? AppColors.primarySoft : AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: addr.isDefault ? AppColors.primary : AppColors.border,
                      width: addr.isDefault ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              addr.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                            ),
                          ),
                          if (addr.isDefault) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                AppI18n.t(lang, 'Default', 'លំនាំដើម'),
                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                          const SizedBox(width: 8),
                          const Spacer(),
                          IconButton(
                            onPressed: () => store.deleteAddress(addr.id),
                            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(addr.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      Text(addr.phone, style: const TextStyle(fontSize: 12, color: AppColors.slate600)),
                      const SizedBox(height: 4),
                      Text(
                        '${addr.address}, ${addr.city}, ${addr.province}',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.slate700),
                      ),
                      if (!addr.isDefault) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => store.setDefaultAddress(addr.id),
                          child: Text(AppI18n.t(lang, 'Set as Default', 'កំណត់ជាលំនាំដើម')),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
      ),
    );
  }
}
