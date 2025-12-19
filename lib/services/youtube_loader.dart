import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config/config.dart';

class YoutubeLoader {
  static Future<Map<String, dynamic>> getVideoMetadata(String videoId) async {
    try {
      final url = Uri.parse(
        '${AppConfig.youtubeDataApiBase}/videos'
        '?id=$videoId'
        '&key=${AppConfig.youtubeApiKey}'
        '&part=snippet,contentDetails,statistics'
      );

      final response = await http.get(url);

      if (response.statusCode != 200) {
        throw Exception('Failed to fetch video metadata: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);
      
      if (data['items'].isEmpty) {
        throw Exception('Video not found: $videoId');
      }

      final item = data['items'][0];
      
      return {
        'videoId': videoId,
        'title': item['snippet']['title'],
        'description': item['snippet']['description'],
        'channelTitle': item['snippet']['channelTitle'],
        'publishedAt': item['snippet']['publishedAt'],
        'duration': item['contentDetails']['duration'],
        'viewCount': item['statistics']['viewCount'],
        'likeCount': item['statistics']['likeCount'],
        'commentCount': item['statistics']['commentCount'],
      };
    } catch (e) {
      throw Exception('Error fetching video metadata: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> getVideoComments(
    String videoId, {
    int maxResults = 20,
  }) async {
    try {
      final url = Uri.parse(
        '${AppConfig.youtubeDataApiBase}/commentThreads'
        '?videoId=$videoId'
        '&key=${AppConfig.youtubeApiKey}'
        '&part=snippet'
        '&maxResults=$maxResults'
        '&textFormat=plainText'
      );

      final response = await http.get(url);

      if (response.statusCode != 200) {
        throw Exception('Failed to fetch comments: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);
      final comments = <Map<String, dynamic>>[];

      for (final item in data['items'] ?? []) {
        final snippet = item['snippet']['topLevelComment']['snippet'];
        comments.add({
          'author': snippet['authorDisplayName'],
          'text': snippet['textDisplay'],
          'likeCount': snippet['likeCount'],
          'publishedAt': snippet['publishedAt'],
        });
      }

      return comments;
    } catch (e) {
      throw Exception('Error fetching comments: $e');
    }
  }

  static String getVideoUrl(String videoId) {
    return 'https://www.youtube.com/watch?v=$videoId';
  }

  static String getThumbnailUrl(String videoId, {String quality = 'high'}) {
    // quality: default, medium, high, standard, maxres
    return 'https://img.youtube.com/vi/$videoId/$quality.jpg';
  }
}
