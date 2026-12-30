import 'package:data/data.dart' show EpgEntry;
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/media_nav.dart';
import '../../core/providers.dart';
import '../../core/session_controller.dart';

/// Longest catch-up window offered in the day picker (panels say up to 14).
const _maxDaysBack = 7;

/// TV guide of one channel: today and, on channels the panel records, the
/// past days. Recorded programmes that ended can be watched again.
///
/// [fromList]: opened from a channel list (not the player): a recorded
/// programme opens the catch-up player on top, the programme on now opens
/// the live channel.
Future<void> showLiveGuideSheet(BuildContext context, MediaItem channel, {bool fromList = false}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.8,
        child: _LiveGuideSheet(channel: channel, fromList: fromList),
      ),
    );

/// "Start over": the programme on now, from its beginning (catch-up link of
/// a running programme). Does nothing without a guide for today.
Future<void> startOverLive(BuildContext context, WidgetRef ref, MediaItem channel) async {
  final list = await ref.read(dayGuideProvider((channelId: channel.id, daysBack: 0)).future);
  final now = DateTime.now();
  final cur = list.where((e) => e.isOnAt(now)).firstOrNull;
  if (cur == null || !context.mounted) return;
  context.pushReplacement(catchupLocation(channel.id, cur, channelName: channel.displayTitle));
}

/// Route for a recorded programme (the catch-up player).
String catchupLocation(String channelId, EpgEntry p, {String? channelName}) => Uri(
      path: '/catchup/$channelId',
      queryParameters: {
        'start': '${p.start.millisecondsSinceEpoch ~/ 1000}',
        'end': '${p.end.millisecondsSinceEpoch ~/ 1000}',
        'title': p.title,
        'ref': ?p.ref,
        'channel': ?channelName,
      },
    ).toString();

class _LiveGuideSheet extends ConsumerStatefulWidget {
  const _LiveGuideSheet({required this.channel, this.fromList = false});

  final MediaItem channel;
  final bool fromList;

  @override
  ConsumerState<_LiveGuideSheet> createState() => _LiveGuideSheetState();
}

class _LiveGuideSheetState extends ConsumerState<_LiveGuideSheet> {
  int _daysBack = 0;

  String _hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String _dayLabel(AppCopy copy, int back) {
    if (back == 0) return copy.guideToday;
    if (back == 1) return copy.guideYesterday;
    final d = DateTime.now().subtract(Duration(days: back));
    return '${d.day}/${d.month}';
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppCopy.ofLanguage(ref.watch(sessionProvider.select((s) => s.language)));
    final c = widget.channel;
    final keeps = ref.watch(catchupDaysProvider(c.id)).valueOrNull ?? 0;
    final days = keeps.clamp(0, _maxDaysBack);
    final guide = ref.watch(dayGuideProvider((channelId: c.id, daysBack: _daysBack)));
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 4),
          child: Text(copy.tvGuide, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 8),
          child: Text(
            '${c.displayTitle} · ${keeps > 0 ? copy.catchupKeeps(keeps) : copy.catchupNone}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
        if (days > 0)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (var b = 0; b <= days; b++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(_dayLabel(copy, b)),
                      selected: b == _daysBack,
                      selectedColor: AppColors.cyan.withValues(alpha: 0.25),
                      onSelected: (_) => setState(() => _daysBack = b),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        Expanded(
          child: guide.when(
            loading: () => Center(child: AppLoader.inline(size: 26)),
            error: (_, _) => _Message(copy.guideLoadFailed),
            data: (list) {
              if (list.isEmpty) return _Message(copy.guideEmpty);
              final firstNow = list.indexWhere((e) => e.end.isAfter(now));
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 24),
                // Today opens at what is on now.
                controller: ScrollController(
                  initialScrollOffset: _daysBack == 0 && firstNow > 2 ? (firstNow - 2) * _rowHeight : 0,
                ),
                itemExtent: _rowHeight,
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final e = list[i];
                  final onNow = e.isOnAt(now);
                  final past = e.end.isBefore(now);
                  final recorded = past && e.archived && keeps > 0;
                  final canWatch = recorded || (onNow && (keeps > 0 || widget.fromList));
                  return ListTile(
                    onTap: canWatch
                        ? () {
                            final nav = GoRouter.of(context);
                            Navigator.of(context).pop();
                            if (!widget.fromList) {
                              nav.pushReplacement(catchupLocation(c.id, e, channelName: c.displayTitle));
                            } else if (onNow) {
                              openMediaBrowse(nav.routerDelegate.navigatorKey.currentContext ?? context, c);
                            } else {
                              nav.push(catchupLocation(c.id, e, channelName: c.displayTitle));
                            }
                          }
                        : null,
                    leading: SizedBox(
                      width: 48,
                      child: Text(
                        _hm(e.start.toLocal()),
                        style: TextStyle(
                          color: onNow ? AppColors.cyan : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: Text(
                      e.title.isEmpty ? '—' : e.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: onNow ? FontWeight.w800 : FontWeight.w600,
                        color: onNow ? AppColors.cyan : (past && !canWatch ? AppColors.textSecondary : null),
                      ),
                    ),
                    subtitle: onNow && keeps <= 0
                        ? LinearProgressIndicator(
                            value: e.progressAt(now),
                            minHeight: 3,
                            color: AppColors.cyan,
                            backgroundColor: AppColors.border,
                          )
                        : onNow
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(copy.startOver, style: TextStyle(color: AppColors.cyan, fontSize: 12)),
                                  const SizedBox(height: 3),
                                  LinearProgressIndicator(
                                    value: e.progressAt(now),
                                    minHeight: 3,
                                    color: AppColors.cyan,
                                    backgroundColor: AppColors.border,
                                  ),
                                ],
                              )
                            : past
                            ? Text(
                                canWatch ? copy.catchupWatch : (keeps > 0 ? copy.catchupNotRecorded : ''),
                                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                              )
                            : null,
                    trailing: canWatch
                        ? Icon(onNow ? Icons.replay_circle_filled_rounded : Icons.play_circle_fill_rounded,
                            color: AppColors.cyan, size: 30)
                        : null,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

const _rowHeight = 64.0;

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
        ),
      );
}
