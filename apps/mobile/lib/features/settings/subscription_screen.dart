import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/account.dart';
import '../../core/backend.dart';
import '../../core/entitlements.dart';
import '../../core/providers.dart';
import '../../core/remote_config.dart';
import '../../core/session_controller.dart';
import '../../widgets/main_app_bar.dart';

class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = AppCopy.ofLanguage(ref.watch(sessionProvider).language);
    final async = ref.watch(subscriptionsProvider);
    final couponsOn = ref.watch(featureEnabledProvider('coupons'));
    return Scaffold(
      appBar: const MainAppBar(showBack: true),
      body: async.when(
        loading: () => Padding(
          padding: const EdgeInsets.all(16),
          child: AppShimmer.block(height: 200),
        ),
        error: (e, _) => AppEmpty(
          icon: Icons.cloud_off_rounded,
          title: copy.couldNotLoad,
          actionLabel: copy.retry,
          onAction: () => ref.invalidate(subscriptionsProvider),
        ),
        data: (list) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    copy.noActiveSubscription,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else
                ..._planBody(copy, list.first),
              if (couponsOn) const _CouponPanel(),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _planBody(AppCopy copy, SubscriptionDto sub) {
    final renew = _prettyDate(sub.renewsAt);
    final daysLeft = _daysRemaining(sub.renewsAt);
    final active = sub.status.toLowerCase() == 'active' ||
        sub.status.toLowerCase() == 'verified';
    return [
      Text(
        copy.subscriptionPackage,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22),
      ),
      const SizedBox(height: 14),
      NeonPulse(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [Color(0xFF14202B), Color(0xFF1A1208)],
            ),
            border: Border.all(
              color: AppColors.gold.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  TechBadge(
                    copy.subscriptionStatusLabel(sub.status),
                    tone: BadgeTone.cyan,
                  ),
                  if (active) ...[
                    const SizedBox(width: 8),
                    TechBadge(
                      copy.badgeVerified,
                      tone: BadgeTone.gold,
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.verified_rounded,
                      color: AppColors.gold,
                      size: 22,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Text(
                sub.packageName,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                ),
              ),
              if (sub.packageCode != null &&
                  !sub.features.any((f) => f.startsWith('profiles:') || f.startsWith('panels:'))) ...[
                const SizedBox(height: 4),
                Text(
                  'SPORT',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (daysLeft != null) ...[
                const SizedBox(height: 8),
                Text(
                  daysLeft <= 0
                      ? copy.expiresToday
                      : copy.daysRemaining(daysLeft),
                  style: TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
              if (renew != null) ...[
                const SizedBox(height: 6),
                Text(
                  copy.expiresOn(renew),
                  style: TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      if (sub.sportsEnabled ||
          sub.features
              .map((e) => e.toLowerCase())
              .contains('sports'))
        _perk(copy.liveSportsPackageIncluded),
      if (sub.maxDevices != null)
        _perk(copy.upToRegisteredDevices(sub.maxDevices!)),
      if (sub.maxConcurrentStreams != null)
        _perk(copy.activeStreamsAtTime(sub.maxConcurrentStreams!)),
      for (final f in sub.features)
        if (f.toLowerCase() != 'sports')
          _perk(_featureLabel(copy, f)),
      const SizedBox(height: 16),
      Text(
        sub.features.any((f) => f.startsWith('profiles:') || f.startsWith('panels:'))
            ? copy.appPlanFooter
            : copy.subscriptionBillingFooter,
        style: TextStyle(
          color: AppColors.textSecondary,
          height: 1.4,
        ),
      ),
      const SizedBox(height: 20),
    ];
  }

  static int? _daysRemaining(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return null;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(dt.year, dt.month, dt.day);
    return end.difference(start).inDays;
  }

  static String? _prettyDate(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  static String _featureLabel(AppCopy copy, String raw) {
    if (raw.startsWith('profiles:')) {
      return copy.maxProfilesOnPlan(int.tryParse(raw.split(':').last) ?? 0);
    }
    if (raw.startsWith('panels:')) {
      return copy.maxPanelsOnPlan(int.tryParse(raw.split(':').last) ?? 0);
    }
    return copy.subscriptionFeatureLabel(raw);
  }

  static Widget _perk(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: AppColors.cyan, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _CouponPanel extends ConsumerStatefulWidget {
  const _CouponPanel();

  @override
  ConsumerState<_CouponPanel> createState() => _CouponPanelState();
}

class _CouponPanelState extends ConsumerState<_CouponPanel> {
  final _code = TextEditingController();
  ReferralCode? _referral;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadReferral();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _loadReferral() async {
    final client = Backend.client;
    if (client == null || !AccountService.signedIn) return;
    try {
      final raw = await client.rpc('get_my_referral_code').timeout(const Duration(seconds: 12));
      if (!mounted) return;
      setState(() => _referral = ReferralCode.tryParse(raw));
    } catch (_) {
      // Referrals stay hidden if the call fails.
    }
  }

  Future<void> _redeem() async {
    final copy = AppCopy.ofLanguage(ref.read(sessionProvider).language);
    if (!AccountService.signedIn) {
      setState(() => _error = copy.couponSignIn);
      return;
    }
    if (!isCouponCodeShape(_code.text)) {
      setState(() => _error = copy.couponRedeemError('not valid'));
      return;
    }
    final client = Backend.client;
    if (client == null) {
      setState(() => _error = copy.couponRedeemError(''));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await client.rpc('redeem_coupon', params: {'p_code': normalizeCouponCode(_code.text)}).timeout(
            const Duration(seconds: 12),
          );
      if (data is Map && data['error'] is String) {
        if (!mounted) return;
        setState(() => _error = copy.couponRedeemError(data['error'] as String));
        return;
      }
      await EntitlementsService.refresh();
      ref.invalidate(subscriptionsProvider);
      if (!mounted) return;
      _code.clear();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(copy.couponRedeemed)));
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() => _error = copy.couponRedeemError(e.message));
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = copy.couponRedeemError(''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppCopy.ofLanguage(ref.watch(sessionProvider).language);
    final signedIn = AccountService.signedIn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(copy.couponCode, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        if (!signedIn)
          Text(copy.couponSignIn, style: TextStyle(color: AppColors.textSecondary))
        else ...[
          TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            enabled: !_busy,
            decoration: InputDecoration(
              hintText: copy.couponCode,
              errorText: _error,
            ),
            onSubmitted: (_) => _redeem(),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: _busy ? null : _redeem,
              child: Text(copy.redeemCoupon),
            ),
          ),
          if (_referral != null && _referral!.isActive) ...[
            const SizedBox(height: 20),
            Text(copy.yourReferralCode, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _referral!.code,
                    style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2, fontSize: 18),
                  ),
                ),
                IconButton(
                  onPressed: () => Clipboard.setData(ClipboardData(text: _referral!.code)),
                  icon: const Icon(Icons.copy_rounded),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}
