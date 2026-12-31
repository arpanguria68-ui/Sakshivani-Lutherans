import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../../core/providers.dart';
import '../../../../shared/widgets/sakshi_openrive_elements.dart';
import '../../../../shared/widgets/tactile_button.dart';
import '../../../onboarding/presentation/widgets/awassi_sheep_mascot.dart';

/// Opens the ethical one-time Sakshi Vani Supporter unlock sheet
/// (designed per `paywall-designer` & `app-attention-loops` standards:
/// transparent one-time price, single clear way out, no countdowns or guilt,
/// and direct Restore / Terms / Privacy links on the surface).
Future<void> showSupporterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext ctx) => const _SupporterSheet(),
  );
}

class _SupporterSheet extends ConsumerStatefulWidget {
  const _SupporterSheet();

  @override
  ConsumerState<_SupporterSheet> createState() => _SupporterSheetState();
}

class _SupporterSheetState extends ConsumerState<_SupporterSheet> {
  bool _adFree = false;
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final bool adFree = await ref.read(localStorageServiceProvider).getAdFree();
    if (mounted) setState(() => _adFree = adFree);
  }

  Future<void> _buy() async {
    if (_pending) return;
    HapticFeedback.mediumImpact();
    setState(() => _pending = true);
    await ref.read(purchaseServiceProvider).buyRemoveAds();
    await _refresh();
    if (mounted) setState(() => _pending = false);
  }

  Future<void> _restore() async {
    if (_pending) return;
    HapticFeedback.selectionClick();
    setState(() => _pending = true);
    await ref.read(purchaseServiceProvider).restorePurchases();
    await _refresh();
    if (mounted) setState(() => _pending = false);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isHi = ref.watch(appStringsProvider).isHi;
    final ProductDetails? product = ref.watch(purchaseServiceProvider).removeAdsProduct;
    final Color primary = isDark ? const Color(0xFFE39E84) : const Color(0xFF93452B);
    final Color ink = isDark ? const Color(0xFFF4EAE2) : const Color(0xFF2D1A0E);
    final Color muted = isDark ? const Color(0xFFCBB6AA) : const Color(0xFF6B3D25);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Clear single way out
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: isHi ? 'बंद करें' : 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: muted),
                ),
              ),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    AwassiSheepMascot(
                      mood: _adFree ? SheepMood.celebrate : SheepMood.wave,
                      size: 88,
                    ),
                    const SizedBox(width: 8),
                    const OpenRiveSupporterHeart(size: 56),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isHi ? 'साक्षी वाणी सहयोगी' : 'Sakshi Vani Supporter',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Newsreader',
                  fontFamilyFallback: const <String>['NotoSerifDevanagari'],
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isHi
                    ? 'एक बार का सहयोग, कोई मासिक सदस्यता नहीं।'
                    : 'One-time unlock, no recurring subscription.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: muted),
              ),
              const SizedBox(height: 18),
              _BenefitRow(
                icon: Icons.menu_book_outlined,
                color: primary,
                ink: ink,
                text: isHi
                    ? 'बाइबल, गीत और प्रश्नोत्तरी बिना विज्ञापन के'
                    : 'Ad-free reading, hymns, and quizzes',
              ),
              const SizedBox(height: 10),
              _BenefitRow(
                icon: Icons.branding_watermark_outlined,
                color: primary,
                ink: ink,
                text: isHi
                    ? 'शेयर कार्ड से ऐप फ़ुटर हटाने का विकल्प'
                    : 'Option to remove the "Made with Sakshi Vani" share footer',
              ),
              const SizedBox(height: 10),
              _BenefitRow(
                icon: Icons.favorite_outline_rounded,
                color: primary,
                ink: ink,
                text: isHi
                    ? 'ऑफ़लाइन हिंदी और मुंडारी सेवा में सीधा सहयोग'
                    : 'Directly supports offline Hindi & Mundari Lutheran ministry',
              ),
              const SizedBox(height: 22),
              if (_adFree)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4B643B).withValues(alpha: isDark ? 0.25 : 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      const Icon(Icons.check_circle_outline_rounded,
                          size: 18, color: Color(0xFF4B643B)),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          isHi
                              ? 'धन्यवाद! सहयोगी अनलॉक सक्रिय है।'
                              : 'Thank you! Supporter unlock is active.',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                TactileButton(
                  color: const Color(0xFF93452B),
                  lipColor: const Color(0xFF6B2E1B),
                  onPressed: _pending || product == null ? null : _buy,
                  child: Center(
                    child: _pending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            product == null
                                ? (isHi ? 'स्टोर उपलब्ध नहीं है' : 'Store unavailable')
                                : (isHi
                                    ? 'अनलॉक करें — ${product.price}'
                                    : 'Unlock Supporter — ${product.price}'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              const SizedBox(height: 12),
              // Compliance footer: Restore Purchases, Terms, Privacy
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                children: <Widget>[
                  TextButton(
                    onPressed: _pending ? null : _restore,
                    child: Text(
                      isHi ? 'खरीदारी पुनर्स्थापित करें' : 'Restore purchases',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.push('/legal/terms');
                    },
                    child: Text(
                      isHi ? 'नियम' : 'Terms',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.push('/legal/privacy');
                    },
                    child: Text(
                      isHi ? 'गोपनीयता' : 'Privacy',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.color,
    required this.ink,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final Color ink;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 14, color: ink, height: 1.35),
          ),
        ),
      ],
    );
  }
}
