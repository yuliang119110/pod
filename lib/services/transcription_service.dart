import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';
import '../config/config.dart';
import '../models/rss_models.dart';

class TranscriptionService {
  static final Dio _dio = Dio();

  static Future<List<TranscriptSegment>> transcribeAudio(
    String audioPath, {
    String provider = 'baidu',
  }) async {
    if (provider == 'baidu') {
      return _transcribeWithBaidu(audioPath);
    } else {
      throw Exception('Unsupported provider: $provider');
    }
  }

  static Future<List<TranscriptSegment>> _transcribeWithBaidu(
    String audioPath,
  ) async {
    try {
      // 获取 access token
      final token = await _getBaiduAccessToken();

      // 读取音频文件
      final audioFile = await _readAudioFile(audioPath);
      final base64Audio = base64Encode(audioFile);

      // 调用百度语音识别 API
      final url = Uri.parse(
        '${AppConfig.baiduAiApiBase}/oauth/2.0/token'
        '?grant_type=client_credentials'
        '&client_id=${AppConfig.baiduApiKey}'
        '&client_secret=${AppConfig.baiduSecretKey}'
      );

      final response = await http.post(
        Uri.parse(
          '${AppConfig.baiduAiApiBase}/rpc/2.0/asr/v1/recognize'
          '?access_token=$token'
        ),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'speech': base64Audio,
          'format': AppConfig.audioFormat,
          'rate': AppConfig.audioSampleRate,
          'channel': AppConfig.audioChannels,
          'cuid': 'flutter_app',
          'token': token,
        }),
      );

      if (response.statusCode != 200) {
        throw Exception('Baidu API error: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);

      if (data['err_no'] != 0) {
        throw Exception('Transcription failed: ${data['err_msg']}');
      }

      // 解析结果
      final segments = <TranscriptSegment>[];
      final result = data['result'] as List;

      double currentTime = 0;
      for (final item in result) {
        final text = item as String;
        final duration = _estimateDuration(text);

        segments.add(TranscriptSegment(
          start: currentTime,
          end: currentTime + duration,
          text: text,
        ));

        currentTime += duration;
      }

      return segments;
    } catch (e) {
      throw Exception('Error transcribing audio: $e');
    }
  }

  static Future<String> _getBaiduAccessToken() async {
    try {
      final response = await http.post(
        Uri.parse(
          '${AppConfig.baiduAiApiBase}/oauth/2.0/token'
          '?grant_type=client_credentials'
          '&client_id=${AppConfig.baiduApiKey}'
          '&client_secret=${AppConfig.baiduSecretKey}'
        ),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to get access token: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);
      return data['access_token'];
    } catch (e) {
      throw Exception('Error getting Baidu access token: $e');
    }
  }

  static Future<List<int>> _readAudioFile(String filePath) async {
    try {
      final file = await _getFile(filePath);
      return await file.readAsBytes();
    } catch (e) {
      throw Exception('Error reading audio file: $e');
    }
  }

  static Future<dynamic> _getFile(String filePath) async {
    // 这里需要根据实际情况处理文件读取
    // 可能需要使用 file_picker 或其他方式
    throw UnimplementedError('File reading not implemented');
  }

  static double _estimateDuration(String text) {
    // 粗略估计：平均每个字符 0.1 秒
    return (text.length * 0.1).clamp(0.5, 10.0);
  }

  static Future<List<TranscriptSegment>> fetchSubtitles(
    String videoIdOrUrl,
  ) async {
    try {
      // 尝试从 YouTube 获取字幕
      final videoId = _extractVideoId(videoIdOrUrl);
      
      // 这里可以集成第三方字幕 API
      // 例如：youtube-transcript-api 的 Dart 实现
      
      return [];
    } catch (e) {
      throw Exception('Error fetching subtitles: $e');
    }
  }

  static String _extractVideoId(String videoIdOrUrl) {
    if (videoIdOrUrl.contains('youtube.com')) {
      return videoIdOrUrl.split('v=').last.split('&').first;
    }
    return videoIdOrUrl;
  }
}
