import 'package:hive_flutter/hive_flutter.dart';
import '../models/rss_models.dart';

class CacheService {
  static const String _feedBoxName = 'youtube_feeds';
  static const String _videoBoxName = 'youtube_videos';
  static const String _subtitleBoxName = 'youtube_subtitles';
  static const String _metadataBoxName = 'youtube_metadata';

  static late Box<Map> _feedBox;
  static late Box<Map> _videoBox;
  static late Box<Map> _subtitleBox;
  static late Box<Map> _metadataBox;

  static Future<void> initialize() async {
    await Hive.initFlutter();
    
    _feedBox = await Hive.openBox<Map>(_feedBoxName);
    _videoBox = await Hive.openBox<Map>(_videoBoxName);
    _subtitleBox = await Hive.openBox<Map>(_subtitleBoxName);
    _metadataBox = await Hive.openBox<Map>(_metadataBoxName);
  }

  // Feed 缓存
  static Future<void> cacheFeed(String channelId, RssFeed feed) async {
    final feedData = {
      'channel': feed.channel,
      'title': feed.title,
      'description': feed.description,
      'link': feed.link,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    await _feedBox.put(channelId, feedData);
  }

  static Map<String, dynamic>? getCachedFeed(String channelId) {
    final data = _feedBox.get(channelId);
    if (data != null) {
      final timestamp = data['timestamp'] as int? ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      // 24 小时缓存
      if (now - timestamp < 24 * 60 * 60 * 1000) {
        return Map<String, dynamic>.from(data);
      }
    }
    return null;
  }

  // 视频缓存
  static Future<void> cacheVideo(String videoId, Map<String, dynamic> videoData) async {
    videoData['timestamp'] = DateTime.now().millisecondsSinceEpoch;
    await _videoBox.put(videoId, videoData);
  }

  static Map<String, dynamic>? getCachedVideo(String videoId) {
    final data = _videoBox.get(videoId);
    if (data != null) {
      return Map<String, dynamic>.from(data);
    }
    return null;
  }

  static Future<void> cacheVideoList(String channelId, List<RssEntry> entries) async {
    final videoIds = entries.map((e) => e.videoId).toList();
    await _videoBox.put('channel_$channelId', {'videoIds': videoIds});
  }

  static List<String>? getCachedVideoList(String channelId) {
    final data = _videoBox.get('channel_$channelId');
    if (data != null) {
      return List<String>.from(data['videoIds'] as List? ?? []);
    }
    return null;
  }

  // 字幕缓存
  static Future<void> cacheSubtitles(
    String videoId,
    String language,
    List<Map<String, dynamic>> subtitles,
  ) async {
    final key = '${videoId}_$language';
    final data = {
      'subtitles': subtitles,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    await _subtitleBox.put(key, data);
  }

  static List<Map<String, dynamic>>? getCachedSubtitles(
    String videoId,
    String language,
  ) {
    final key = '${videoId}_$language';
    final data = _subtitleBox.get(key);
    if (data != null) {
      return List<Map<String, dynamic>>.from(data['subtitles'] as List? ?? []);
    }
    return null;
  }

  // 元数据缓存
  static Future<void> cacheMetadata(
    String videoId,
    Map<String, dynamic> metadata,
  ) async {
    metadata['timestamp'] = DateTime.now().millisecondsSinceEpoch;
    await _metadataBox.put(videoId, metadata);
  }

  static Map<String, dynamic>? getCachedMetadata(String videoId) {
    final data = _metadataBox.get(videoId);
    if (data != null) {
      return Map<String, dynamic>.from(data);
    }
    return null;
  }

  // 清除过期缓存
  static Future<void> clearExpiredCache() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final expireTime = 24 * 60 * 60 * 1000; // 24 小时

    // 清除 feed 缓存
    for (final key in _feedBox.keys) {
      final data = _feedBox.get(key);
      if (data != null) {
        final timestamp = data['timestamp'] as int? ?? 0;
        if (now - timestamp > expireTime) {
          await _feedBox.delete(key);
        }
      }
    }

    // 清除 video 缓存
    for (final key in _videoBox.keys) {
      final data = _videoBox.get(key);
      if (data != null && data['timestamp'] != null) {
        final timestamp = data['timestamp'] as int;
        if (now - timestamp > expireTime) {
          await _videoBox.delete(key);
        }
      }
    }

    // 清除 subtitle 缓存
    for (final key in _subtitleBox.keys) {
      final data = _subtitleBox.get(key);
      if (data != null) {
        final timestamp = data['timestamp'] as int? ?? 0;
        if (now - timestamp > expireTime) {
          await _subtitleBox.delete(key);
        }
      }
    }

    // 清除 metadata 缓存
    for (final key in _metadataBox.keys) {
      final data = _metadataBox.get(key);
      if (data != null) {
        final timestamp = data['timestamp'] as int? ?? 0;
        if (now - timestamp > expireTime) {
          await _metadataBox.delete(key);
        }
      }
    }
  }

  // 清除所有缓存
  static Future<void> clearAllCache() async {
    await _feedBox.clear();
    await _videoBox.clear();
    await _subtitleBox.clear();
    await _metadataBox.clear();
  }

  // 获取缓存统计
  static Map<String, int> getCacheStats() {
    return {
      'feeds': _feedBox.length,
      'videos': _videoBox.length,
      'subtitles': _subtitleBox.length,
      'metadata': _metadataBox.length,
    };
  }
}
