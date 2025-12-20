import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:pod/app/api/api_config.dart';

/// 百度语音识别 API 服务
class AudioApi {
  static const String _tag = '[AUDIO_API]';
  static String? _accessToken;
  static DateTime? _tokenExpiry;

  /// 获取 Access Token
  static Future<String?> getAccessToken() async {
    // 检查缓存的 token 是否有效
    if (_accessToken != null && _tokenExpiry != null) {
      if (DateTime.now().isBefore(_tokenExpiry!)) {
        return _accessToken;
      }
    }

    print('$_tag 获取 Access Token...');

    try {
      final url = '${ApiConfig.asrTokenUrl}?grant_type=client_credentials'
          '&client_id=${ApiConfig.asrApiKey}'
          '&client_secret=${ApiConfig.asrSecretKey}';

      final response = await http.post(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _accessToken = data['access_token'];
        final expiresIn = data['expires_in'] as int;
        _tokenExpiry = DateTime.now().add(Duration(seconds: expiresIn - 60));
        print('$_tag Token 获取成功');
        return _accessToken;
      } else {
        print('$_tag Token 获取失败: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('$_tag Token 获取异常: $e');
      return null;
    }
  }

  /// 语音识别 - PCM 格式
  static Future<String?> recognizePcm(Uint8List audioData) async {
    return _recognize(audioData, 'pcm');
  }

  /// 语音识别 - WAV 格式
  static Future<String?> recognizeWav(Uint8List audioData) async {
    return _recognize(audioData, 'wav');
  }

  /// 语音识别核心方法
  static Future<String?> _recognize(Uint8List audioData, String format) async {
    print('$_tag 开始语音识别...');
    print('$_tag 音频大小: ${audioData.length} bytes');
    print('$_tag 格式: $format');

    final token = await getAccessToken();
    if (token == null) {
      print('$_tag 无法获取 Token');
      return null;
    }

    try {
      final base64Audio = base64Encode(audioData);

      final body = jsonEncode({
        'format': format,
        'rate': 16000,
        'channel': 1,
        'cuid': ApiConfig.asrAppId,
        'token': token,
        'speech': base64Audio,
        'len': audioData.length,
      });

      final response = await http.post(
        Uri.parse(ApiConfig.asrUrl),
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      print('$_tag Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('$_tag Response: $data');
        if (data['err_no'] == 0) {
          final result = (data['result'] as List).join('');
          print('$_tag 识别成功: $result');
          return result;
        } else {
          print('$_tag 识别失败: ${data['err_msg']}');
          return null;
        }
      } else {
        print('$_tag 请求失败: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('$_tag 识别异常: $e');
      return null;
    }
  }
}
