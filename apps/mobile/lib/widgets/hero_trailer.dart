import 'dart:async';

import 'package:data/data.dart'
    show DeviceCapabilitiesStore, DeviceTier, youtubeTrailerUri;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/remote_config.dart';

/// Admin switches (Banners page): trailer in the Home banner on/off and how
/// long the still image shows first.
const kHeroTrailerKey = 'home.hero_trailer';
const kHeroTrailerDelayKey = 'home.hero_trailer_delay_s';

/// YouTube video id from a trailer value (id or youtube URL), or null.
String? youtubeVideoId(String? raw) =>
    youtubeTrailerUri(raw)?.queryParameters['v'];

/// The banner's trailer: after [delay] on the visible slide, a muted,
/// looping YouTube embed fades in over the backdrop — only once it is really
/// playing, so a blocked or missing video never shows a black box or an
/// error. Player buttons are off and touches go to the banner underneath.
/// YouTube's own small attribution may still appear (its terms, D32).
class HeroTrailer extends ConsumerStatefulWidget {
  const HeroTrailer({super.key, required this.videoId, required this.active});

  final String videoId;

  /// This slide is the one on screen (others stop their video).
  final bool active;

  @override
  ConsumerState<HeroTrailer> createState() => _HeroTrailerState();
}

class _HeroTrailerState extends ConsumerState<HeroTrailer> {
  WebViewController? _web;
  Timer? _start;
  bool _playing = false;

  bool get _allowed {
    if (kIsWeb) return false;
    final c = ref.read(remoteConfigProvider);
    if (!c.boolSetting(kHeroTrailerKey, true)) return false;
    if (!ref.read(featureEnabledProvider('trailers'))) return false;
    // Low-end boxes / phones keep the still image (memory + decoder).
    return DeviceCapabilitiesStore.instance.current?.tier != DeviceTier.low;
  }

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(covariant HeroTrailer old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active || old.videoId != widget.videoId) _arm();
  }

  void _arm() {
    _start?.cancel();
    if (!widget.active || !_allowed) {
      _stop();
      return;
    }
    final delay = ref
        .read(remoteConfigProvider)
        .intSetting(kHeroTrailerDelayKey, 2)
        .clamp(0, 15);
    _start = Timer(Duration(seconds: delay), _load);
  }

  void _stop() {
    if (_web == null && !_playing) return;
    setState(() {
      _web = null;
      _playing = false;
    });
  }

  void _load() {
    if (!mounted || !widget.active) return;
    final web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel(
        'OnnTrailer',
        onMessageReceived: (m) {
          if (!mounted) return;
          final playing = m.message == 'playing';
          if (playing != _playing) setState(() => _playing = playing);
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          // Never leave the embed (YouTube logo / title links).
          onNavigationRequest: (r) =>
              r.url.startsWith('https://www.youtube-nocookie.com/embed/') ||
                  r.url.startsWith('about:') ||
                  r.url.startsWith('https://onnplayer.com')
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
        ),
      )
      ..loadHtmlString(
        _html(widget.videoId),
        baseUrl: 'https://onnplayer.com/',
      );
    setState(() => _web = web);
  }

  /// Muted autoplay loop, no controls, scaled a little so the video fills the
  /// banner (16:10) without letterbox bars.
  static String _html(String id) =>
      '''
<!DOCTYPE html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
<style>html,body{margin:0;height:100%;background:#000;overflow:hidden}
#p{position:absolute;top:50%;left:50%;width:120%;height:120%;transform:translate(-50%,-50%);pointer-events:none}</style></head>
<body><div id="p"></div>
<script src="https://www.youtube.com/iframe_api"></script>
<script>
function onYouTubeIframeAPIReady(){
  new YT.Player('p',{host:'https://www.youtube-nocookie.com',videoId:'$id',
    playerVars:{autoplay:1,mute:1,controls:0,loop:1,playlist:'$id',playsinline:1,rel:0,
      modestbranding:1,iv_load_policy:3,disablekb:1,fs:0,cc_load_policy:0,origin:'https://onnplayer.com'},
    events:{
      onReady:function(e){e.target.mute();e.target.playVideo();},
      onStateChange:function(e){OnnTrailer.postMessage(e.data===1?'playing':'stopped');},
      onError:function(){OnnTrailer.postMessage('error');}
    }});
}
</script></body></html>''';

  @override
  void dispose() {
    _start?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final web = _web;
    if (web == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: _playing ? 1 : 0,
        duration: const Duration(milliseconds: 600),
        child: WebViewWidget(controller: web),
      ),
    );
  }
}
