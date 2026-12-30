import 'dart:async';

import 'package:data/data.dart'
    show ConnectionStatus, SpeedTest, SpeedClass, SpeedTestResult;
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend.dart';
import '../../core/panels.dart';
import '../../core/remote_config.dart';
import '../../core/session_controller.dart';
import '../connect/panel_copy.dart';
import '../../widgets/main_app_bar.dart';

/// C28: Connection diagnostic — internet reachability + API timings.
class ConnectionDiagnosticScreen extends ConsumerStatefulWidget {
  const ConnectionDiagnosticScreen({super.key});

  @override
  ConsumerState<ConnectionDiagnosticScreen> createState() =>
      _ConnectionDiagnosticScreenState();
}

class _ConnectionDiagnosticScreenState
    extends ConsumerState<ConnectionDiagnosticScreen> {
  bool _running = false;
  String? _error;
  _DiagResult? _result;
  // Measured download speed (client 20 Oct #10: show "50 / 100 / 300 Mbps").
  SpeedTest? _speedTest;
  double? _liveMbps;
  SpeedTestResult? _speed;
  bool _speedFailed = false;

  Future<void> _run() async {
    if (_running) return;
    setState(() {
      _running = true;
      _error = null;
      _result = null;
      _speed = null;
      _liveMbps = null;
      _speedFailed = false;
    });
    try {
      // 1. Onn Player service (Supabase): the tiny "is my config current?" call.
      final sw = Stopwatch()..start();
      Object? serviceErr;
      try {
        final client = Backend.client;
        if (client == null) throw StateError('offline');
        await client
            .rpc(
              'get_app_config',
              params: {
                'p_platform': 'android',
                'p_app_version': '0',
                if (RemoteConfigService.current.version > 0)
                  'p_known_version': RemoteConfigService.current.version,
              },
            )
            .timeout(const Duration(seconds: 15));
      } catch (e) {
        serviceErr = e;
      }
      final configMs = sw.elapsedMilliseconds;

      // 2. The user's main panel: one normal panel check (no extra logins
      //    beyond what the app does on start).
      final panel = PanelsService.manager.primary;
      String? panelLabel;
      Object? panelErr;
      var panelMs = 0;
      if (panel != null) {
        sw
          ..reset()
          ..start();
        final checked = await PanelsService.manager.recheck(panel.id);
        panelMs = sw.elapsedMilliseconds;
        if (checked == null || !mounted) {
          panelErr = 'unavailable';
        } else {
          panelLabel =
              '${checked.name} · ${panelStatusText(checked, AppCopy.ofLanguage(ref.read(sessionProvider).language))}';
          final ok =
              checked.status == ConnectionStatus.active ||
              checked.status == ConnectionStatus.connected;
          if (!ok) panelErr = checked.status.name;
        }
      }
      if (!mounted) return;
      final test = _speedTest = SpeedTest();
      try {
        _speed = await test.run(
          onProgress: (m) {
            if (mounted) setState(() => _liveMbps = m);
          },
        );
      } catch (_) {
        _speedFailed = true;
      }
      if (!mounted) return;
      setState(() {
        _result = _DiagResult(
          serviceMs: configMs,
          serviceError: serviceErr != null,
          hasPanel: panel != null,
          panelLabel: panelLabel,
          panelMs: panelMs,
          panelError: panelErr != null,
          at: DateTime.now(),
        );
        _running = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _running = false;
      });
    }
  }

  @override
  void dispose() {
    _speedTest?.cancel();
    super.dispose();
  }

  String _verdict(AppCopy copy, SpeedClass q) => switch (q) {
    SpeedClass.uhd => copy.speedUhd,
    SpeedClass.hd => copy.speedHd,
    SpeedClass.sd => copy.speedSd,
    SpeedClass.poor => copy.speedPoor,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_run()));
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppCopy.ofLanguage(
      ref.watch(sessionProvider.select((s) => s.language)),
    );
    final r = _result;
    return Scaffold(
      appBar: const MainAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            copy.connectionDiagnostic,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22),
          ),
          const SizedBox(height: 8),
          Text(
            copy.connectionDiagnosticHint,
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          SpeedReadout(
            title: copy.speedTitle,
            mbps: _speed?.mbps ?? _liveMbps,
            running: _running,
            verdict: _speedFailed
                ? copy.speedFailed
                : _speed == null
                ? null
                : _verdict(copy, _speed!.quality),
            verdictColor: _speedFailed || (_speed?.quality == SpeedClass.poor)
                ? AppColors.live
                : AppColors.match,
          ),
          const SizedBox(height: 16),
          if (_error != null)
            Text(_error!, style: TextStyle(color: AppColors.live)),
          if (r != null) ...[
            _row(
              copy.diagApiConfig,
              r.serviceError
                  ? '${r.serviceMs} ms · ${copy.diagUnavailable}'
                  : '${r.serviceMs} ms',
              error: r.serviceError,
            ),
            _row(
              copy.diagApiAccount,
              !r.hasPanel
                  ? copy.diagNoPanel
                  : '${r.panelLabel ?? copy.diagUnavailable} · ${r.panelMs} ms',
              error: r.hasPanel && r.panelError,
            ),
            _row(
              copy.diagCheckedAt,
              r.at
                  .toLocal()
                  .toIso8601String()
                  .replaceFirst('T', ' ')
                  .substring(0, 19),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _running ? null : () => unawaited(_run()),
            icon: const Icon(Icons.speed_rounded),
            label: Text(copy.diagRunAgain),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool error = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(
                  color: error ? AppColors.live : AppColors.cyan,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiagResult {
  const _DiagResult({
    required this.serviceMs,
    required this.serviceError,
    required this.hasPanel,
    required this.panelLabel,
    required this.panelMs,
    required this.panelError,
    required this.at,
  });
  final int serviceMs;
  final bool serviceError;
  final bool hasPanel;
  final String? panelLabel;
  final int panelMs;
  final bool panelError;
  final DateTime at;
}
