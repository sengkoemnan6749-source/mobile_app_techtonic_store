import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/i18n.dart';
import '../state/app_state.dart';

class LanguageFlagPill extends StatelessWidget {
  final bool darkSurface;

  const LanguageFlagPill({super.key, this.darkSurface = true});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final isKm = store.isKhmer;
    final flagAsset = isKm ? 'assets/images/flag_kh.png' : 'assets/images/flag_us.png';
    final code = isKm ? 'KH' : 'EN';

    return Tooltip(
      message: AppI18n.t(
        store.language,
        'Switch to Khmer',
        'ប្តូរទៅភាសាអង់គ្លេស',
      ),
      child: Material(
        color: darkSurface
            ? Colors.white.withValues(alpha: 0.14)
            : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () => store.setLanguage(isKm ? 'en' : 'km'),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: darkSurface
                    ? Colors.white.withValues(alpha: 0.24)
                    : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3.5),
                    border: Border.all(
                      color: darkSurface
                          ? Colors.white.withValues(alpha: 0.35)
                          : AppColors.border,
                      width: 0.7,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: Image.asset(
                      flagAsset,
                      width: 20,
                      height: 14,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  code,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: darkSurface ? Colors.white : AppColors.slate800,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
