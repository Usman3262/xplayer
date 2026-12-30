import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'download_engine.dart';

/// What a fetched HLS playlist contains.
class HlsPlaylist {
  const HlsPlaylist({this.variants = const [], this.segments = const [], this.encrypted = false, this.live = false});

  /// Master playlist: variant playlists, best (highest bandwidth) first.
  final List<Uri> variants;

  /// Media playlist: segment URLs in play order.
  final List<Uri> segments;

  /// `#EXT-X-KEY` with a method other than NONE (not supported offline yet).
  final bool encrypted;

  /// No `#EXT-X-ENDLIST`: a live / growing playlist (cannot be downloaded).
  final bool live;

  static bool looksLikeHls(String body) => body.trimLeft().startsWith('#EXTM3U');

  /// Parses [body]; relative URLs resolve against [base] (the playlist URL).
  static HlsPlaylist parse(String body, Uri base) {
    final lines = const LineSplitter().convert(body).map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final variants = <(int, Uri)>[];
    final segments = <Uri>[];
    var encrypted = false;
    var ended = false;
    int? pendingBandwidth;
    var expectSegment = false;
    for (final l in lines) {
      if (l.startsWith('#EXT-X-STREAM-INF')) {
        final m = RegExp(r'BANDWIDTH=(\d+)').firstMatch(l);
        pendingBandwidth = m == null ? 0 : int.parse(m.group(1)!);
      } else if (l.startsWith('#EXTINF')) {
        expectSegment = true;
      } else if (l.startsWith('#EXT-X-KEY')) {
        final m = RegExp(r'METHOD=([A-Z0-9-]+)').firstMatch(l);
        if (m != null && m.group(1) != 'NONE') encrypted = true;
      } else if (l.startsWith('#EXT-X-ENDLIST')) {
        ended = true;
      } else if (!l.startsWith('#')) {
        final uri = base.resolve(l);
        if (pendingBandwidth != null) {
          variants.add((pendingBandwidth, uri));
          pendingBandwidth = null;
        } else if (expectSegment) {
          segments.add(uri);
          expectSegment = false;
        }
      }
    }
    variants.sort((a, b) => b.$1.compareTo(a.$1));
    return HlsPlaylist(
      variants: [for (final v in variants) v.$2],
      segments: segments,
      encrypted: encrypted,
      live: segments.isNotEmpty && !ended,
    );
  }
}

/// Downloads an HLS VOD (movie / episode) into one MPEG-TS file: the
/// segments are written back to back, which players read as one stream.
///
/// Resume: a small `<target>.hls` side file keeps how many segments and
/// bytes are already in the file; a restart truncates to that size and goes
/// on from the next segment. URLs are never logged or put in messages.
class HlsDownloader {
  HlsDownloader({HttpClient Function()? clientFactory}) : _clientFactory = clientFactory ?? HttpClient.new;

  final HttpClient Function() _clientFactory;

  static const _maxPlaylistBytes = 4 * 1024 * 1024;

  Future<DownloadStop> run({
    required Uri url,
    required File target,
    required DownloadCancelToken cancel,
    Map<String, String> headers = const {},
    void Function(int received, int? total)? onProgress,
  }) async {
    if (cancel.isCancelled) return DownloadStop.cancelled;
    final client = _clientFactory()
      ..connectionTimeout = const Duration(seconds: 20)
      ..idleTimeout = const Duration(seconds: 20);
    cancel.addListener(() => client.close(force: true));
    final side = File('${target.path}.hls');
    RandomAccessFile? out;
    try {
      // Master → best variant → media playlist (at most 2 hops).
      var playlistUrl = url;
      var list = HlsPlaylist.parse(await _text(client, playlistUrl, headers), playlistUrl);
      if (list.variants.isNotEmpty) {
        playlistUrl = list.variants.first;
        list = HlsPlaylist.parse(await _text(client, playlistUrl, headers), playlistUrl);
      }
      if (list.encrypted) throw DownloadTransferException('This stream is encrypted and cannot be saved offline');
      if (list.live) throw DownloadTransferException('This is a live stream and cannot be saved');
      if (list.segments.isEmpty) throw DownloadTransferException('The panel sent an empty playlist');

      await target.parent.create(recursive: true);
      var done = 0;
      var bytes = 0;
      if (await side.exists() && await target.exists()) {
        final m = jsonDecode(await side.readAsString()) as Map<String, dynamic>;
        done = (m['segments'] as num?)?.toInt() ?? 0;
        bytes = (m['bytes'] as num?)?.toInt() ?? 0;
        if (done > list.segments.length || bytes > await target.length()) {
          done = 0;
          bytes = 0;
        }
      }
      out = await target.open(mode: done == 0 ? FileMode.write : FileMode.append);
      await out.truncate(bytes);
      await out.setPosition(bytes);

      int? estimate() => done == 0 ? null : (bytes / done * list.segments.length).round();
      onProgress?.call(bytes, estimate());
      var last = DateTime.now();
      for (var i = done; i < list.segments.length; i++) {
        if (cancel.isCancelled) return DownloadStop.cancelled;
        final data = await _bytes(client, list.segments[i], headers, cancel);
        if (cancel.isCancelled) return DownloadStop.cancelled;
        await out.writeFrom(data);
        bytes += data.length;
        done = i + 1;
        await side.writeAsString(jsonEncode({'segments': done, 'bytes': bytes}), flush: true);
        final now = DateTime.now();
        if (now.difference(last) >= const Duration(milliseconds: 500)) {
          last = now;
          onProgress?.call(bytes, estimate());
        }
      }
      await out.flush();
      await out.close();
      out = null;
      try {
        await side.delete();
      } catch (_) {}
      onProgress?.call(bytes, bytes);
      return DownloadStop.completed;
    } on DownloadTransferException {
      rethrow;
    } on FileSystemException catch (e) {
      throw DownloadTransferException('Storage error: ${e.osError?.message ?? e.message}');
    } catch (e) {
      if (cancel.isCancelled) return DownloadStop.cancelled;
      throw DownloadTransferException('Network error (${e.runtimeType})');
    } finally {
      try {
        await out?.close();
      } catch (_) {}
      client.close(force: true);
    }
  }

  Future<String> _text(HttpClient client, Uri url, Map<String, String> headers) async {
    final res = await _get(client, url, headers);
    final buf = BytesBuilder(copy: false);
    await for (final c in res) {
      buf.add(c);
      if (buf.length > _maxPlaylistBytes) throw DownloadTransferException('Playlist too large');
    }
    final body = utf8.decode(buf.takeBytes(), allowMalformed: true);
    if (!HlsPlaylist.looksLikeHls(body)) throw DownloadTransferException('The panel did not send a playlist');
    return body;
  }

  Future<List<int>> _bytes(HttpClient client, Uri url, Map<String, String> headers, DownloadCancelToken cancel) async {
    // One retry per segment: panels drop single requests now and then.
    for (var attempt = 0;; attempt++) {
      try {
        final res = await _get(client, url, headers);
        final buf = BytesBuilder(copy: false);
        await for (final c in res) {
          if (cancel.isCancelled) break;
          buf.add(c);
        }
        return buf.takeBytes();
      } on DownloadTransferException catch (e) {
        if (attempt >= 1 || e.needsReauthorize || e.lineBusy || cancel.isCancelled) rethrow;
      } on SocketException {
        if (attempt >= 1 || cancel.isCancelled) rethrow;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  }

  Future<HttpClientResponse> _get(HttpClient client, Uri url, Map<String, String> headers) async {
    final req = await client.getUrl(url);
    headers.forEach(req.headers.set);
    final res = await req.close();
    if (res.statusCode != 200) {
      await res.drain<void>().catchError((_) {});
      throw DownloadTransferException('Source answered HTTP ${res.statusCode}', statusCode: res.statusCode);
    }
    return res;
  }
}
