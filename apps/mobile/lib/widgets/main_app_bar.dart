import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:data/data.dart' show Entitlements;

import '../core/entitlements.dart';
import '../core/account.dart';
import '../core/profile_nav.dart';
import '../core/app_log.dart';
import '../core/demo_mode.dart';
import '../core/design_preview.dart';
import '../core/push_notifications.dart';
import '../core/remote_config.dart';
import '../core/session_controller.dart';
import '../core/ui_sound.dart';

class MainAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const MainAppBar({
    super.key,
    this.showBack = false,
    this.centerTitle = false,
  });

  final bool showBack;
  final bool centerTitle;

  @override
  Size get preferredSize => const Size.fromHeight(78);

  void _goOnce(BuildContext context, String path) {
    final loc = GoRouterState.of(context).matchedLocation;
    if (loc == path || loc.startsWith('$path/')) return;
    // Push so system/app-bar back returns toward Home instead of leaving the app.
    context.push(path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final copy = AppCopy.ofLanguage(session.language);
    final profile = session.activeProfile;
    // 31 Dec: no "CK" placeholder (old brand) and no VIP for everyone. Guests
    // get a person icon; accounts their avatar / initials; the plan pill only
    // shows a paid plan.
    final signedIn = session.isLoggedIn || AccountService.signedIn;
    final email = AccountService.user.value?.email ?? '';
    final initials =
        profile?.initials ?? (email.isNotEmpty ? email[0].toUpperCase() : '');
    // Demo: the same pill reads DEMO instead of VIP
    final demo = ref.watch(demoModeProvider);

    final searchOn = ref.watch(featureEnabledProvider('search'));
    void openSearch() {
      playUiTap(ref);
      AppLog.tap('app_bar.search');
      // Search stays inside the section it is opened from; Home and
      // pages outside the tabs search everything.
      final tab = StatefulNavigationShell.maybeOf(context)?.currentIndex;
      final scope = switch (tab) {
        1 => 'movie',
        2 => 'series',
        3 => 'live',
        4 => 'sports',
        _ => null,
      };
      _goOnce(context, scope == null ? '/search' : '/search?scope=$scope');
    }

    // Onn Player top bar (design 2026-12-30): menu · search pill · profile.
    // Inner pages keep Back + logo.
    return AppBar(
      toolbarHeight: 78,
      centerTitle: false,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      leadingWidth: 56,
      leading: showBack
          ? IconButton(
              tooltip: copy.playbackBack,
              onPressed: () {
                playUiTap(ref);
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/home');
                }
              },
              icon: const AppBackIcon(size: 22),
            )
          : IconButton(
              key: const Key('app-bar-menu'),
              tooltip: copy.menu,
              onPressed: () {
                playUiTap(ref);
                AppLog.tap('app_bar.menu');
                _goOnce(context, '/settings');
              },
              icon: const Icon(Icons.menu_rounded, size: 28),
            ),
      titleSpacing: 4,
      title: showBack || !searchOn
          ? const Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: 1,
              child: AppLogo(height: 30, alignToStart: true),
            )
          : _SearchPill(label: copy.searchAnything, onTap: openSearch),
      actions: [
        if (ref.watch(featureEnabledProvider('notification_inbox')))
          IconButton(
            tooltip: copy.notifications,
            onPressed: () {
              playUiTap(ref);
              AppLog.tap('app_bar.inbox');
              _goOnce(context, '/inbox');
            },
            icon: Badge(
              isLabelVisible: ref.watch(unreadNotificationsProvider) > 0,
              label: Text(
                '${ref.watch(unreadNotificationsProvider).clamp(1, 99)}',
                style: const TextStyle(fontSize: 10),
              ),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
        if (showBack && searchOn)
          IconButton(
            tooltip: copy.search,
            onPressed: openSearch,
            icon: const Icon(Icons.search_rounded),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: 4,
            end: 16,
            top: 6,
            bottom: 6,
          ),
          child: GestureDetector(
            onTap: () {
              playUiTap(ref);
              AppLog.tap('app_bar.profile');
              _goOnce(context, '/my-account');
            },
            onLongPress: () {
              playUiTap(ref);
              AppLog.tap('app_bar.profiles');
              openProfilePicker(context, ref);
            },
            child: ValueListenableBuilder<Entitlements>(
              valueListenable: EntitlementsService.current,
              builder: (context, plan, _) {
                final key = plan.planKey.toLowerCase();
                final paid = signedIn && key.isNotEmpty && key != 'free';
                final pill = demo && !isDesignPreview
                    ? 'DEMO'
                    : (paid ? key.toUpperCase() : null);
                return SizedBox(
                  width: 40,
                  height: pill != null ? 42 : 34,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    clipBehavior: Clip.none,
                    children: [
                      if (signedIn && avatarStyleFor(profile?.avatar) != null)
                        ProfileAvatar(
                          initials: initials,
                          token: profile?.avatar,
                          size: 34,
                        )
                      else
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.surfaceElevated,
                            border: Border.all(
                              color: signedIn
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: 1.4,
                            ),
                          ),
                          child: signedIn && initials.isNotEmpty
                              ? Text(
                                  initials,
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                )
                              : Icon(
                                  Icons.person_rounded,
                                  size: 20,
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
                              border: Border.all(
                                color: AppColors.background,
                                width: 1,
                              ),
                            ),
                            child: Text(
                              pill.length > 7 ? pill.substring(0, 7) : pill,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 7.5,
                                fontWeight: FontWeight.w900,
                                height: 1.1,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Outlined "Search …" pill in the top bar (design 2026-12-30).
class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        key: const Key('app-bar-search'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.textSecondary.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
