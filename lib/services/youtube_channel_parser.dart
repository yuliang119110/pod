import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config/config.dart';

class YoutubeChannelParser {
  /// 从 YouTube 频道链接提取频道 ID
  static String extractChannelId(String channelUrl) {
    // 处理不同格式的 URL
    if (channelUrl.contains('/channel/')) {
      return channelUrl.split('/channel/').last.split('/').first;
    } else if (channelUrl.contains('/c/')) {
      return channelUrl.split('/c/').last.split('/').first;
    } else if (channelUrl.contains('@')) {
      return channelUrl.split('@').last.split('/').first;
    }
    return channelUrl;
  }

  /// 从频道用户名获取频道 ID
  static Future<String> getChannelIdFromUsername(String username) async {
    try {
      final url = Uri.parse(
        '${AppConfig.youtubeDataApiBase}/search'
        '?part=snippet'
        '&q=$username'
        '&type=channel'
        '&key=${AppConfig.youtubeApiKey}'
      );

      final response = await http.get(url);

      if (response.statusCode != 200) {
        throw Exception('Failed to search channel: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);
      if (data['items'].isEmpty) {
        throw Exception('Channel not found: $username');
      }

      return data['items'][0]['id']['channelId'];
    } catch (e) {
      throw Exception('Error getting channel ID: $e');
    }
  }

  /// 获取频道的所有视频 ID
  static Future<List<String>> getChannelVideoIds(
    String channelId, {
    int maxResults = 50,
  }) async {
    try {
      final videoIds = <String>[];
      String? nextPageToken;

      do {
        final url = Uri.parse(
          '${AppConfig.youtubeDataApiBase}/search'
          '?part=snippet'
          '&channelId=$channelId'
          '&type=video'
          '&order=date'
          '&maxResults=$maxResults'
          '&key=${AppConfig.youtubeApiKey}'
          '${nextPageToken != null ? '&pageToken=$nextPageToken' : ''}'
        );

        final response = await http.get(url);

        if (response.statusCode != 200) {
          throw Exception('Failed to fetch videos: ${response.statusCode}');
        }

        final data = jsonDecode(response.body);

        for (final item in data['items'] ?? []) {
          if (item['id']['kind'] == 'youtube#video') {
            videoIds.add(item['id']['videoId']);
          }
        }

        nextPageToken = data['nextPageToken'];
      } while (nextPageToken != null && videoIds.length < maxResults);

      return videoIds.take(maxResults).toList();
    } catch (e) {
      throw Exception('Error getting channel videos: $e');
    }
  }

  /// 获取频道信息
  static Future<Map<String, dynamic>> getChannelInfo(String channelId) async {
    try {
      final url = Uri.parse(
        '${AppConfig.youtubeDataApiBase}/channels'
        '?part=snippet,statistics,contentDetails'
        '&id=$channelId'
        '&key=${AppConfig.youtubeApiKey}'
      );

      final response = await http.get(url);

      if (response.statusCode != 200) {
        throw Exception('Failed to fetch channel info: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);

      if (data['items'].isEmpty) {
        throw Exception('Channel not found: $channelId');
      }

      final channel = data['items'][0];

      return {
        'channelId': channelId,
        'title': channel['snippet']['title'],
        'description': channel['snippet']['description'],
        'thumbnail': channel['snippet']['thumbnails']['default']['url'],
        'subscriberCount': channel['statistics']['subscriberCount'],
        'videoCount': channel['statistics']['videoCount'],
        'viewCount': channel['statistics']['viewCount'],
        'uploadPlaylistId': channel['contentDetails']['relatedPlaylists']['uploads'],
      };
    } catch (e) {
      throw Exception('Error getting channel info: $e');
    }
  }

  /// 生成 RSS feed URL
  static String generateRssFeedUrl(String channelId) {
    return 'https://www.youtube.com/feeds/videos.xml?channel_id=$channelId';
  }

  /// 验证 YouTube 链接
  static bool isValidYoutubeUrl(String url) {
    final youtubeRegex = RegExp(
      r'(https?://)?(www\.)?(youtube|youtu|youtube-nocookie)\.(com|be)/',
      caseSensitive: false,
    );
    return youtubeRegex.hasMatch(url);
  }

  /// 验证频道链接
  static bool isChannelUrl(String url) {
    return url.contains('/channel/') ||
        url.contains('/c/') ||
        url.contains('@') ||
        url.contains('youtube.com/user/');
  }
}
