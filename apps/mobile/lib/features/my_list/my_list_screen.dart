import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:domain/domain.dart';

import '../../core/downloads_controller.dart';
import '../../core/library_controller.dart';
import '../../core/media_nav.dart';
import '../../core/providers.dart';
import '../../core/session_controller.dart';
import '../../widgets/main_app_bar.dart';

class MyListScreen extends ConsumerWidget {
  const MyListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(myListProvider);
    final copy = AppCopy.ofLanguage(
      ref.watch(sessionProvider.select((s) => s.language)),
    );
    return Scaffold(
      appBar: const MainAppBar(showBack: true),
      body: list.when(
        loading: () => AppShimmer.twoColumnCards(),
        error: (e, _) => AppEmpty(
          icon: Icons.cloud_off_rounded,
          title: copy.couldNotLoad,
          actionLabel: copy.retry,
          onAction: () => ref.invalidate(myListProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return AppEmpty(
              title: copy.listEmptyTitle,
              subtitle: copy.listEmptySubtitle,
              icon: Icons.bookmark_add_outlined,
              actionLabel: copy.exploreTrending,
              onAction: () => context.go('/home'),
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              await ref.read(libraryProvider.notifier).syncFromRemote();
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
                  child: Text(
                    copy.myList,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 26,
                    ),
                  ),
                ),
                for (final item in items) _WatchCard(item: item, copy: copy),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Onn Player watch-list card (design 2026-12-30): poster, title + rating,
/// a short meta line, red Play and an outlined Download.
class _WatchCard extends ConsumerWidget {
  const _WatchCard({required this.item, required this.copy});

  final MediaItem item;
  final AppCopy copy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rating = PosterRatingBadge.label(item.rating);
    final canDownload = item.kind == MediaKind.movie && !item.isLive;
    final dl = ref.watch(
      appDownloadsProvider.select(
        (l) => l.where((d) => d.id == item.id).firstOrNull,
      ),
    );
    final meta = [
      if (item.durationLabel != null) item.durationLabel!,
      if (item.year != null) '${item.year}',
      ...copy.genres(item.genres).take(1),
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => openMediaBrowse(context, item),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 96,
                height: 132,
                child: RemoteImage(
                  url: item.posterUrl,
                  width: 96,
                  height: 132,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SizedBox(
              height: 132,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.displayTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 18,
                            height: 1.15,
                          ),
                        ),
                      ),
                      if (rating != null) ...[
                        const SizedBox(width: 6),
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            rating,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: AppColors.gold,
                        ),
                      ],
                      InkResponse(
                        radius: 18,
                        onTap: () => ref
                            .read(libraryProvider.notifier)
                            .toggleMyList(item.id, item: item),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: 6),
                          child: Tooltip(
                            message: copy.remove,
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (meta.isNotEmpty)
                    Text(
                      meta.join('  |  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  if (item.progress != null) ...[
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: item.progress,
                      minHeight: 3,
                      backgroundColor: Colors.white12,
                      color: AppColors.primary,
                    ),
                  ],
                  const Spacer(),
                  Row(
                    children: [
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(84, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        onPressed: () {
                          // Resume → player; otherwise details-first (P1.9).
                          if (item.progress != null) {
                            openMediaPlayback(context, item);
                          } else {
                            openMediaBrowse(context, item);
                          }
                        },
                        child: Text(
                          item.progress != null ? copy.resume : copy.play,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (canDownload) ...[
                        const SizedBox(width: 10),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            minimumSize: const Size(84, 38),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            side: BorderSide(
                              color: AppColors.textPrimary.withValues(
                                alpha: 0.85,
                              ),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          onPressed: () {
                            if (dl == null) {
                              ref
                                  .read(appDownloadsProvider.notifier)
                                  .enqueue(item);
                            } else if (dl.status == DownloadStatus.completed) {
                              context.push(
                                '/offline/${Uri.encodeComponent(item.id)}',
                              );
                            } else {
                              context.push('/downloads');
                            }
                          },
                          child: Text(
                            switch (dl?.status) {
                              null => copy.download,
                              DownloadStatus.completed => copy.downloaded,
                              DownloadStatus.downloading =>
                                '${((dl!.fraction ?? 0) * 100).round()}%',
                              DownloadStatus.queued => copy.downloadQueued,
                              DownloadStatus.paused => copy.downloadPaused,
                              _ => copy.downloadFailed,
                            },
                            maxLines: 1,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
