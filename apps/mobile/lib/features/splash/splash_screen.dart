import 'dart:async';

import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design_preview.dart';
import '../../core/app_log.dart';
import '../../core/app_update.dart';
import '../../core/app_update_provider.dart';
import '../../core/launch_sound.dart';
import '../../core/providers.dart';
import '../../core/panels.dart';
import '../../core/session_controller.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _navigated = false;
  bool _nativeRemoved = false;
  late final Future<AppUpdateInfo> _updateCheck;
  bool _animDone = false;
  bool _stingStarted = false;

  @override
  void initState() {
    super.initState();
    _updateCheck = checkAppUpdate();
    AppLog.action('splash.init');
    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  Future<void> _boot() async {
    if (!mounted) return;
    // Start sound ASAP — don't wait for image decode.
    _startSting();
    // Reveal Flutter UI immediately; precache in background so low-end
    // phones are not stuck on native splash decoding large brand PNGs.
    _removeNativeSplash();
    unawaited(_precacheBrand());
    unawaited(_prefetchHome());
  }

  /// Start loading Home while the 1.8–3.2 s brand animation plays; Home's
  /// first request used to wait for the animation to end (19 Oct, live
  /// server). Only for a signed-in session with a profile.
  Future<void> _prefetchHome() async {
    final until = DateTime.now().add(const Duration(seconds: 4));
    while (mounted && !ref.read(sessionProvider).bootstrapped) {
      if (DateTime.now().isAfter(until)) return;
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
    if (!mounted) return;
    final session = ref.read(sessionProvider);
    if (!session.isLoggedIn || session.activeProfileId == null) return;
    AppLog.action('splash.prefetch_home');
    ref.read(homeFeedProvider.future).ignore();
    ref
        .read(catalogRepositoryProvider)
        .getCategories(MediaKind.live)
        .ignore();
  }

  Future<void> _precacheBrand() async {
    if (!mounted) return;
    try {
      final low =
          DeviceCapabilitiesStore.instance.current?.tier == DeviceTier.low;
      final jobs = <Future<void>>[
        precacheImage(
          const AssetImage(
            AppAssets.wordmark,
            package: AppAssets.package,
          ),
          context,
        ),
        precacheImage(
          const AssetImage(
            AppAssets.logoLockup,
            package: AppAssets.package,
          ),
          context,
        ),
        precacheImage(
          const AssetImage(
            AppAssets.logoLockupRtl,
            package: AppAssets.package,
          ),
          context,
        ),
      ];
      // Heavy mark PNG is optional on LOW — SVG mark is used on splash.
      if (!low) {
        jobs.add(
          precacheImage(
            const AssetImage(
              AppAssets.logoMark,
              package: AppAssets.package,
            ),
            context,
          ),
        );
      }
      await Future.wait(jobs).timeout(const Duration(seconds: 2));
    } catch (e) {
      AppLog.info('Splash', 'precache skipped: $e');
    }
  }

  void _startSting() {
    if (_stingStarted) return;
    _stingStarted = true;
    AppLog.action('splash.play_sting');
    // Fire-and-forget; player survives this route via launch_sound holder.
    playAppLaunchSting();
  }

  void _removeNativeSplash() {
    if (_nativeRemoved) return;
    _nativeRemoved = true;
    AppLog.action('splash.native_removed');
    FlutterNativeSplash.remove();
  }

  void _onAnimComplete() {
    AppLog.action('splash.anim_complete');
    _animDone = true;
    _tryGoNext();
  }

  Future<void> _tryGoNext() async {
    if (_navigated || !mounted || !_animDone) return;
    final session = ref.read(sessionProvider);
    if (!session.bootstrapped) {
      Future<void>.delayed(const Duration(milliseconds: 80), _tryGoNext);
      return;
    }
    _navigated = true;
    _removeNativeSplash();

    try {
      final update = await _updateCheck;
      if (!mounted) return;
      if (update.required) {
        AppLog.nav('splash→update');
        ref.read(pendingUpdateProvider.notifier).state = update;
        context.go('/update');
        return;
      }
      if (update.offerUpdate && (update.updateUrl ?? '').isNotEmpty) {
        ref.read(optionalUpdateProvider.notifier).state = update;
      }
    } catch (e) {
      AppLog.info('Splash', 'update check skipped: $e');
    }

    if (!mounted) return;
    final next = !session.onboardingDone
        ? '/onboarding'
        : !PanelsService.hasPanel
        ? '/connect'
        : session.isLoggedIn && !session.profileSelected
        ? '/profiles'
        : '/home';
    AppLog.nav('splash→next', to: next);
    if (isDesignPreview) {
      context.go(kPreviewRoute);
      return;
    }
    context.go(next);
    // Client 18 Oct #4: started without internet → straight to downloads.
    if (session.offline && next == '/home') context.push('/downloads');
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // Task #143 #1: smaller launch mark (was ~22% / up to 140).
    final markH = (size.shortestSide * 0.16).clamp(72.0, 110.0);
    // Wordmark stays much smaller than the mark (client brand feedback).
    final wordH = (size.shortestSide * 0.028).clamp(12.0, 18.0);

    ref.listen(sessionProvider.select((s) => s.bootstrapped), (_, ready) {
      if (ready) _tryGoNext();
    });

    // Onn Player splash (design 2026-12-30): black fading to deep red, the
    // ffmpeg-made intro animation in the middle, then the next page.
    final introW = (size.shortestSide * 0.62).clamp(200.0, 340.0);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.55, 1],
                colors: [AppColors.background, AppColors.background, AppColors.secondary],
              ),
            ),
          ),
          Center(
            child: _IntroAnimation(
              width: introW,
              onFirstFrame: _removeNativeSplash,
              onComplete: _onAnimComplete,
              fallback: AppSplashBrand(
                markHeight: markH,
                wordmarkHeight: wordH,
                duration: const Duration(milliseconds: 1800),
                onFirstFrame: _removeNativeSplash,
                onComplete: _onAnimComplete,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


/// Plays the intro animation once and reports when it is done. The image
/// decoder plays animated WebP natively (no video player at start-up).
class _IntroAnimation extends StatefulWidget {
  const _IntroAnimation({
    required this.width,
    required this.onFirstFrame,
    required this.onComplete,
    required this.fallback,
  });

  final double width;
  final VoidCallback onFirstFrame;
  final VoidCallback onComplete;
  final Widget fallback;

  @override
  State<_IntroAnimation> createState() => _IntroAnimationState();
}

class _IntroAnimationState extends State<_IntroAnimation> {
  bool _failed = false;
  bool _started = false;
  Timer? _done;

  @override
  void dispose() {
    _done?.cancel();
    super.dispose();
  }

  void _start() {
    if (_started) return;
    _started = true;
    widget.onFirstFrame();
    _done = Timer(AppAssets.introDuration, widget.onComplete);
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return widget.fallback;
    return Image.asset(
      AppAssets.introAnimation,
      package: AppAssets.package,
      width: widget.width,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, _) {
        if (frame != null) WidgetsBinding.instance.addPostFrameCallback((_) => _start());
        return child;
      },
      errorBuilder: (context, _, _) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_failed) setState(() => _failed = true);
        });
        return const SizedBox.shrink();
      },
    );
  }
}
