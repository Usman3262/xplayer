import 'package:data/data.dart' show Entitlements;
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/account.dart';
import '../core/demo_mode.dart';
import '../core/design_preview.dart';
import '../core/entitlements.dart';
import '../core/session_controller.dart';

/// The user's picture everywhere (top bar, Settings, My account), 31 Dec:
/// guests → a person icon; accounts → chosen avatar or initials; a plan pill
/// only for a paid plan (DEMO in the demo). Replaces the old "CK" / always-VIP
/// placeholder.
class UserAvatar extends ConsumerWidget {
  const UserAvatar({super.key, this.size = 34, this.showPlan = true});

  final double size;
  final bool showPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final demo = ref.watch(demoModeProvider);
    final profile = session.activeProfile;
    final signedIn = session.isLoggedIn || AccountService.signedIn;
    final email = AccountService.user.value?.email ?? '';
    final initials =
        profile?.initials ?? (email.isNotEmpty ? email[0].toUpperCase() : '');
    return ValueListenableBuilder<Entitlements>(
      valueListenable: EntitlementsService.current,
      builder: (context, plan, _) {
        final key = plan.planKey.toLowerCase();
        final paid = signedIn && key.isNotEmpty && key != 'free';
        final pill = !showPlan
            ? null
            : (demo && !isDesignPreview
                  ? 'DEMO'
                  : (paid ? key.toUpperCase() : null));
        final pillH = size * 0.24;
        return SizedBox(
          width: size + 6,
          height: pill != null ? size + pillH * 0.6 : size,
          child: Stack(
            alignment: Alignment.topCenter,
            clipBehavior: Clip.none,
            children: [
              if (signedIn && avatarStyleFor(profile?.avatar) != null)
                ProfileAvatar(
                  initials: initials,
                  token: profile?.avatar,
                  size: size,
                )
              else
                Container(
                  width: size,
                  height: size,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceElevated,
                    border: Border.all(
                      color: signedIn ? AppColors.primary : AppColors.border,
                      width: 1.4,
                    ),
                  ),
                  child: signedIn && initials.isNotEmpty
                      ? Text(
                          initials,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: size * 0.36,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : Icon(
                          Icons.person_rounded,
                          size: size * 0.58,
                          color: AppColors.textSecondary,
                        ),
                ),
              if (pill != null)
                Positioned(
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.background, width: 1),
                    ),
                    child: Text(
                      pill.length > 7 ? pill.substring(0, 7) : pill,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: (size * 0.22).clamp(7.0, 10.0),
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
