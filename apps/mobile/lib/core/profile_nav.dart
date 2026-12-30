import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'account.dart';
import 'session_controller.dart';

/// True when the profile picker can open: the router (app_router.dart) only
/// allows `/profiles` for a signed-in session or an app account whose
/// profiles are loaded. Everyone else is redirected to `/home`.
bool canOpenProfilePicker(WidgetRef ref) {
  final session = ref.read(sessionProvider);
  if (session.isLoggedIn) return true;
  return AccountService.signedIn && session.profiles.isNotEmpty;
}

/// Opens the profile picker, or — for a guest — the account offer.
///
/// Pushing `/profiles` as a guest made the router redirect the pushed page to
/// `/home` while `/home` was already on the stack: two pages with the same
/// key → Navigator assertion (the red "profile switch" screen, 2026-12-28).
void openProfilePicker(BuildContext context, WidgetRef ref) {
  if (canOpenProfilePicker(ref)) {
    final loc = GoRouterState.of(context).matchedLocation;
    if (loc == '/profiles') return;
    context.push('/profiles');
    return;
  }
  final copy = AppCopy.ofLanguage(ref.read(sessionProvider).language);
  if (ref.read(accountPolicyProvider).accountsOn) {
    context.push('/account-offer');
    return;
  }
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(copy.profilesNeedAccount)));
}
