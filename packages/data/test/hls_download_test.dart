import 'dart:io';

import 'package:data/data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final base = Uri.parse('http://panel.example/vod/abc/index.m3u8?token=t');

  test('master playlist: best variant first, relative urls resolved', () {
    const body = '#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=800000\nlow.m3u8\n'
        '#EXT-X-STREAM-INF:BANDWIDTH=4000000,RESOLUTION=1920x1080\nhd/high.m3u8\n';
    final p = HlsPlaylist.parse(body, base);
    expect(p.variants.map((u) => u.path), ['/vod/abc/hd/high.m3u8', '/vod/abc/low.m3u8']);
    expect(p.segments, isEmpty);
  });

  test('media playlist: segments in order, vod vs live, encryption', () {
    const vod = '#EXTM3U\n#EXT-X-TARGETDURATION:10\n#EXTINF:10,\ns1.ts\n#EXTINF:10,\nhttp://cdn.example/s2.ts\n#EXT-X-ENDLIST\n';
    final p = HlsPlaylist.parse(vod, base);
    expect(p.segments.map((u) => u.toString()), ['http://panel.example/vod/abc/s1.ts', 'http://cdn.example/s2.ts']);
    expect(p.live, isFalse);
    expect(p.encrypted, isFalse);
    expect(HlsPlaylist.parse(vod.replaceAll('#EXT-X-ENDLIST\n', ''), base).live, isTrue);
    expect(HlsPlaylist.parse(vod.replaceFirst('#EXT-X-TARGETDURATION:10', '#EXT-X-KEY:METHOD=AES-128,URI="k"'), base).encrypted, isTrue);
    expect(HlsPlaylist.looksLikeHls('  #EXTM3U\n'), isTrue);
    expect(HlsPlaylist.looksLikeHls('<html>'), isFalse);
  });

  test('downloads all segments into one file and resumes after a stop', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    var failSegment3 = true;
    server.listen((req) async {
      final path = req.uri.path;
      if (path == '/master.m3u8') {
        req.response.write('#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1\nmedia.m3u8\n');
      } else if (path == '/media.m3u8') {
        req.response.write('#EXTM3U\n${[for (var i = 1; i <= 4; i++) '#EXTINF:5,\nseg$i.ts\n'].join()}#EXT-X-ENDLIST\n');
      } else if (path.startsWith('/seg')) {
        final n = path.substring(4, 5);
        if (n == '3' && failSegment3) {
          req.response.statusCode = 403;
        } else {
          req.response.add(List.filled(100, int.parse(n)));
        }
      }
      await req.response.close();
    });
    final dir = await Directory.systemTemp.createTemp('hls');
    final target = File('${dir.path}/movie.ts');
    final url = Uri.parse('http://127.0.0.1:${server.port}/master.m3u8');
    final d = HlsDownloader();

    await expectLater(
      d.run(url: url, target: target, cancel: DownloadCancelToken()),
      throwsA(isA<DownloadTransferException>().having((e) => e.statusCode, 'status', 403)),
    );
    expect(await target.length(), 200, reason: 'segments 1–2 kept');

    failSegment3 = false;
    int? lastTotal;
    final stop = await d.run(url: url, target: target, cancel: DownloadCancelToken(), onProgress: (_, t) => lastTotal = t);
    expect(stop, DownloadStop.completed);
    final bytes = await target.readAsBytes();
    expect(bytes.length, 400);
    expect([bytes[0], bytes[100], bytes[200], bytes[300]], [1, 2, 3, 4]);
    expect(lastTotal, 400);
    expect(await File('${target.path}.hls').exists(), isFalse);
    await server.close(force: true);
    await dir.delete(recursive: true);
  });
}
