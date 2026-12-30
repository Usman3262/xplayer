import 'package:domain/domain.dart' show AppBrand;
import 'package:data/data.dart' show DemoContent;
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/panels.dart';
import '../../core/session_controller.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  static const _pageCount = 4;

  static final _meta = [
    (icon: Icons.hd_rounded, accent: AppColors.cyan),
    (icon: Icons.sports_soccer_rounded, accent: AppColors.magenta),
    (icon: Icons.devices_rounded, accent: AppColors.gold),
    (icon: Icons.shield_moon_rounded, accent: AppColors.cyan),
  ];

  List<({String title, String body, IconData icon, Color accent})> _pages(
    AppCopy copy,
  ) =>
      [
        (
          title: copy.onboardTitle1,
          body: copy.onboardBody1,
          icon: _meta[0].icon,
          accent: _meta[0].accent,
        ),
        (
          title: copy.onboardTitle2,
          body: copy.onboardBody2,
          icon: _meta[1].icon,
          accent: _meta[1].accent,
        ),
        (
          title: copy.onboardTitle3,
          body: copy.onboardBody3,
          icon: _meta[2].icon,
          accent: _meta[2].accent,
        ),
        (
          title: copy.onboardTitle4,
          body: copy.onboardBody4,
          icon: _meta[3].icon,
          accent: _meta[3].accent,
        ),
      ];

  Future<void> _finish() async {
    debugPrint('[ACTION] onboarding.complete');
    await ref.read(sessionProvider.notifier).completeOnboarding();
    if (!mounted) return;
    context.go(PanelsService.hasPanel ? '/home' : '/connect');
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(sessionProvider.select((s) => s.language));
    final copy = AppCopy.ofLanguage(language);
    final pages = _pages(copy);
    // Onn Player welcome (design 2026-12-30): poster collage fading into
    // black, the app name in red, a short line per page, red Get Started.
    final posters = [for (final m in DemoContent.movies) m.posterUrl].whereType<String>().toList();
    final last = _index == _pageCount - 1;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: MediaQuery.sizeOf(context).height * 0.62,
            child: _PosterCollage(posters: posters),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      AppLanguageToggle(
                        language: language,
                        onChanged: (v) => ref.read(sessionProvider.notifier).setLanguage(v),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _finish,
                        child: Text(copy.skip, style: const TextStyle(color: Colors.white70)),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 5),
                Text(
                  AppBrand.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    shadows: const [Shadow(blurRadius: 18, color: Colors.black)],
                  ),
                ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.15, end: 0),
                const Spacer(flex: 2),
                SizedBox(
                  height: 120,
                  child: PageView.builder(
                    controller: _page,
                    itemCount: _pageCount,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (context, i) {
                      final p = pages[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          children: [
                            Text(
                              p.title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              p.body,
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: AppColors.textSecondary, height: 1.4, fontSize: 14),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_pageCount, (i) {
                    final active = i == _index;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: active ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: active ? AppColors.primary : Colors.white24,
                      ),
                    );
                  }),
                ),
                const Spacer(flex: 2),
                Padding(
                  padding: const EdgeInsets.fromLTRB(48, 0, 48, 36),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      key: const Key('onboarding-next'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () {
                        if (last) {
                          _finish();
                        } else {
                          _page.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
                        }
                      },
                      child: Text(
                        last ? copy.getStarted : copy.next,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


/// Tilted grid of posters that fades into the page colour at the bottom.
class _PosterCollage extends StatelessWidget {
  const _PosterCollage({required this.posters});

  final List<String> posters;

  @override
  Widget build(BuildContext context) {
    if (posters.isEmpty) return const SizedBox.shrink();
    return ShaderMask(
      shaderCallback: (r) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0, 0.55, 1],
        colors: [Colors.white, Colors.white, Colors.transparent],
      ).createShader(r),
      blendMode: BlendMode.dstIn,
      child: Opacity(
        opacity: 0.55,
        child: OverflowBox(
          maxWidth: double.infinity,
          maxHeight: double.infinity,
          child: Transform.rotate(
            angle: -0.08,
            child: SizedBox(
              width: 560,
              child: GridView.count(
                crossAxisCount: 4,
                childAspectRatio: 2 / 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (var i = 0; i < 16; i++)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: RemoteImage(url: posters[(i * 3 + i ~/ 4) % posters.length], fit: BoxFit.cover),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
