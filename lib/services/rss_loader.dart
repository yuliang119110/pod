import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import 'package:flutter/foundation.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/rss_models.dart';

class RssLoader {
  static Future<RssFeed> parseFeed(String feedUrl) async {
    try {
      final normalizedUrl = await _normalizeFeedUrl(feedUrl);
      debugPrint('[RSS] start load: $normalizedUrl (from: $feedUrl)');

      final response = await http.get(Uri.parse(normalizedUrl)).timeout(
        Duration(seconds: 10),
        onTimeout: () {
          debugPrint('[RSS] HTTP request timeout, trying fallback');
          throw Exception('Request timeout');
        },
      );

      if (response.statusCode != 200) {
        final previewBody = response.body.length > 200
            ? response.body.substring(0, 200)
            : response.body;
        debugPrint(
            '[RSS] load failed ${response.statusCode} body: $previewBody');
        final fallback = await _loadViaExplode(feedUrl, normalizedUrl);
        if (fallback != null) return fallback;
        throw Exception('Failed to load RSS feed: ${response.statusCode}');
      }

      final document = XmlDocument.parse(response.body);
      final channelElements = document.findAllElements('channel');
      if (channelElements.isEmpty) {
        debugPrint('[RSS] no channel element, fallback to explode');
        final fallback = await _loadViaExplode(feedUrl, normalizedUrl);
        if (fallback != null) return fallback;
        throw Exception('RSS channel element missing');
      }
      final channel = channelElements.first;

      final title = channel.findElements('title').first.text;
      final description = channel.findElements('description').first.text;
      final link = channel.findElements('link').first.text;

      final entries = <RssEntry>[];

      for (final item in channel.findElements('item')) {
        final videoId = _extractVideoId(item);
        if (videoId.isNotEmpty) {
          entries.add(RssEntry(
            id: item.findElements('guid').isNotEmpty
                ? item.findElements('guid').first.text
                : '',
            videoId: videoId,
            title: item.findElements('title').isNotEmpty
                ? item.findElements('title').first.text
                : '',
            link: item.findElements('link').isNotEmpty
                ? item.findElements('link').first.text
                : '',
            description: item.findElements('description').isNotEmpty
                ? item.findElements('description').first.text
                : '',
            author: item.findElements('author').isNotEmpty
                ? item.findElements('author').first.text
                : '',
            published: _parseDate(item),
            thumbnail: _extractThumbnail(item),
          ));
        }
      }

      return RssFeed(
        channel: link,
        title: title,
        description: description,
        link: link,
        entries: entries,
      );
    } on HandshakeException catch (e) {
      debugPrint('[RSS] SSL handshake error (likely network restriction): $e');
      debugPrint('[RSS] trying youtube_explode_dart fallback...');
      final fallback = await _loadViaExplode(feedUrl, feedUrl);
      if (fallback != null) return fallback;
      throw Exception(
          'Network restriction detected. Please use VPN or try "Channel Link" mode: $e');
    } catch (e) {
      debugPrint('[RSS] error: $e');
      debugPrint('[RSS] trying youtube_explode_dart fallback...');
      final fallback = await _loadViaExplode(feedUrl, feedUrl);
      if (fallback != null) return fallback;
      throw Exception('Error parsing RSS feed: $e');
    }
  }

  static Future<String> _normalizeFeedUrl(String feedUrl) async {
    // 已经是 feed 但可能 channel_id 错写成 handle 时尝试修正
    if (feedUrl.contains('feeds/videos.xml')) {
      final uri = Uri.tryParse(feedUrl);
      final cid = uri?.queryParameters['channel_id'];
      if (cid != null && cid.isNotEmpty && !_looksLikeChannelId(cid)) {
        final resolved =
            await _resolveHandleToChannelId('https://www.youtube.com/@$cid');
        if (resolved != null && resolved.isNotEmpty) {
          debugPrint(
              '[RSS] channel_id looked like handle, resolved to: $resolved');
          return 'https://www.youtube.com/feeds/videos.xml?channel_id=$resolved';
        }
      }
      return feedUrl;
    }

    // Handle https://www.youtube.com/channel/CHANNEL_ID
    final channelMatch =
        RegExp(r'youtube\.com/channel/([A-Za-z0-9_-]+)').firstMatch(feedUrl);
    if (channelMatch != null) {
      final id = channelMatch.group(1);
      return 'https://www.youtube.com/feeds/videos.xml?channel_id=$id';
    }

    // User-style URL https://www.youtube.com/user/USERNAME
    final userMatch =
        RegExp(r'youtube\.com/user/([A-Za-z0-9_-]+)').firstMatch(feedUrl);
    if (userMatch != null) {
      final user = userMatch.group(1);
      return 'https://www.youtube.com/feeds/videos.xml?user=$user';
    }

    // Handle (@handle) -> resolve to channel_id via youtube_explode_dart
    if (feedUrl.contains('youtube.com/@')) {
      final id = await _resolveHandleToChannelId(feedUrl);
      if (id != null && id.isNotEmpty) {
        debugPrint('[RSS] handle resolved to channel_id: $id');
        return 'https://www.youtube.com/feeds/videos.xml?channel_id=$id';
      }
      debugPrint('[RSS] handle resolve failed, using original url');
    }

    return feedUrl;
  }

  static Future<String?> _resolveHandleToChannelId(String handleUrl) async {
    final yt = YoutubeExplode();
    try {
      // 尝试按 handle 解析（可接受 @handle 或其 URL）
      final channel = await yt.channels.getByHandle(handleUrl);
      return channel.id.value;
    } catch (e) {
      // 兜底再尝试按用户名解析
      try {
        final channel = await yt.channels.getByUsername(handleUrl);
        return channel.id.value;
      } catch (_) {
        debugPrint('[RSS] handle resolve error: $e');
        return null;
      }
    } finally {
      yt.close();
    }
  }

  static Future<RssFeed?> _loadViaExplode(
    String originalUrl,
    String normalizedUrl, {
    int limit = 30,
  }) async {
    try {
      final yt = YoutubeExplode();

      String? channelId;
      String? handle;
      String? username;

      // 从 normalizedUrl 或原始 url 提取参数
      final uri = Uri.tryParse(normalizedUrl);
      final origUri = Uri.tryParse(originalUrl);

      final cidParam = uri?.queryParameters['channel_id'];
      if (cidParam != null && cidParam.isNotEmpty) {
        if (_looksLikeChannelId(cidParam)) {
          channelId = cidParam;
        } else {
          handle = cidParam;
        }
      }

      handle ??= _extractHandle(origUri?.path ?? originalUrl);
      if (handle == null && originalUrl.contains('youtube.com/@')) {
        handle = originalUrl.split('youtube.com/').last.replaceFirst('@', '');
      }

      channelId ??=
          _extractChannelId(originalUrl) ?? _extractChannelId(normalizedUrl);
      username ??=
          _extractUsername(originalUrl) ?? _extractUsername(normalizedUrl);

      // 优先 handle -> channelId
      if (channelId == null && handle != null) {
        try {
          final ch = await yt.channels.getByHandle(handle);
          channelId = ch.id.value;
          debugPrint('[RSS] fallback resolve handle -> channel_id: $channelId');
        } catch (e) {
          debugPrint('[RSS] fallback handle resolve error: $e');
        }
      }

      if (channelId == null && username != null) {
        try {
          final ch = await yt.channels.getByUsername(username);
          channelId = ch.id.value;
          debugPrint('[RSS] fallback username -> channel_id: $channelId');
        } catch (e) {
          debugPrint('[RSS] fallback username resolve error: $e');
        }
      }

      if (channelId == null) {
        debugPrint('[RSS] fallback: no channel id resolved');
        return null;
      }

      final channel = await yt.channels.get(channelId);
      final uploads =
          await yt.channels.getUploads(channelId).take(limit).toList();

      final entries = uploads
          .map((v) => RssEntry(
                id: v.id.value,
                videoId: v.id.value,
                title: v.title,
                link: v.url,
                description: v.description,
                author: v.author,
                published: v.uploadDate ?? v.publishDate ?? DateTime.now(),
                thumbnail: _bestThumb(v.thumbnails),
              ))
          .toList();

      return RssFeed(
        channel: channel.url,
        title: channel.title,
        description: channel.title,
        link: channel.url,
        entries: entries,
      );
    } catch (e) {
      debugPrint('[RSS] fallback explode error: $e');
      return null;
    }
  }

  static String? _bestThumb(ThumbnailSet set) {
    return set.maxResUrl.isNotEmpty
        ? set.maxResUrl
        : set.standardResUrl.isNotEmpty
            ? set.standardResUrl
            : set.highResUrl.isNotEmpty
                ? set.highResUrl
                : set.mediumResUrl.isNotEmpty
                    ? set.mediumResUrl
                    : set.lowResUrl;
  }

  static String? _extractHandle(String input) {
    final match = RegExp(r'@([A-Za-z0-9_-]+)').firstMatch(input);
    return match?.group(1);
  }

  static String? _extractChannelId(String input) {
    final match =
        RegExp(r'youtube\.com/channel/([A-Za-z0-9_-]+)').firstMatch(input);
    if (match != null) return match.group(1);
    final uri = Uri.tryParse(input);
    final cid = uri?.queryParameters['channel_id'];
    if (cid != null && cid.isNotEmpty && _looksLikeChannelId(cid)) return cid;
    return null;
  }

  static String? _extractUsername(String input) {
    final match =
        RegExp(r'youtube\.com/user/([A-Za-z0-9_-]+)').firstMatch(input);
    return match?.group(1);
  }

  static bool _looksLikeChannelId(String value) {
    return value.length >= 22 && value.startsWith('UC');
  }

  static String _extractVideoId(XmlElement item) {
    // 从 YouTube RSS 的 yt:videoId 标签提取
    final videoIdElements = item.findAllElements('videoId');
    if (videoIdElements.isNotEmpty) {
      return videoIdElements.first.text;
    }

    // 备选：从 link 中提取
    final link = item.findElements('link').isNotEmpty
        ? item.findElements('link').first.text
        : '';

    if (link.contains('youtube.com/watch?v=')) {
      return link.split('v=').last.split('&').first;
    }

    return '';
  }

  static String? _extractThumbnail(XmlElement item) {
    final mediaElements = item.findAllElements('thumbnail');
    if (mediaElements.isNotEmpty) {
      return mediaElements.first.getAttribute('url');
    }
    return null;
  }

  static DateTime _parseDate(XmlElement item) {
    try {
      final pubDate = item.findElements('pubDate').isNotEmpty
          ? item.findElements('pubDate').first.text
          : '';

      if (pubDate.isNotEmpty) {
        return DateTime.parse(pubDate);
      }
    } catch (e) {
      // 忽略解析错误
    }

    return DateTime.now();
  }
}
