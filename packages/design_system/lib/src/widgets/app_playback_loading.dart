import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../assets/app_assets.dart';

/// Playback-open loader: the Onn mark inside a spinning red ring, then
/// "Loading…". Indeterminate by default (no fake % — brief §2.2 / Phase 2).
class AppPlaybackLoading extends StatelessWidget {
  const AppPlaybackLoading({
    super.key,
    this.progress,
    this.label = 'Loading',
    this.logoHeight = 40,
    this.indeterminate = true,
  });

  /// Optional real 0.0–1.0 progress. Ignored when [indeterminate] is true.
  final double? progress;
  final String label;
  final double logoHeight;
  final bool indeterminate;

  @override
  Widget build(BuildContext context) {
    final showPct = !indeterminate && progress != null;
    final pct = ((progress ?? 0) * 100).round().clamp(0, 100);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Onn mark inside a spinning red ring (30 Dec: the old bolt animation
        // was the previous brand's).
        SizedBox(
          width: logoHeight * 1.9,
          height: logoHeight * 1.9,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: showPct ? progress!.clamp(0.0, 1.0) : null,
                  strokeWidth: 2.5,
                  color: AppColors.primary,
                  backgroundColor: Colors.white12,
                ),
              ),
              Image.asset(
                AppAssets.logoMark,
                package: AppAssets.package,
                height: logoHeight * 1.15,
                filterQuality: FilterQuality.medium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          showPct ? '$label… $pct%' : '$label…',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }
}
