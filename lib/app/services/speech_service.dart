import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

/// 语音识别服务 - 使用 speech_to_text
class SpeechService {
  static const String _tag = '[SPEECH]';
  
  final SpeechToText _speech = SpeechToText();
  bool _isInitialized = false;
  String? _chineseLocaleId;
  
  String _lastResult = '';
  Function(String)? onResult;
  Function(String)? onFinalResult;
  Function()? onListeningStarted;
  Function()? onListeningStopped;

  /// 初始化
  Future<bool> init() async {
    if (_isInitialized) return true;
    
    try {
      _isInitialized = await _speech.initialize(
        onStatus: (status) {
          print('$_tag Status: $status');
          if (status == 'listening') {
            onListeningStarted?.call();
          } else if (status == 'notListening' || status == 'done') {
            onListeningStopped?.call();
          }
        },
        onError: (error) {
          print('$_tag Error: ${error.errorMsg}');
        },
      );
      
      print('$_tag 初始化: $_isInitialized');
      
      if (_isInitialized) {
        // 查找中文 locale
        final locales = await _speech.locales();
        print('$_tag 可用语言数量: ${locales.length}');
        
        // 优先查找简体中文
        for (final locale in locales) {
          final id = locale.localeId.toLowerCase();
          if (id.contains('zh') && (id.contains('cn') || id.contains('hans'))) {
            _chineseLocaleId = locale.localeId;
            print('$_tag 找到简体中文: $_chineseLocaleId');
            break;
          }
        }
        
        // 如果没找到简体中文，尝试任何中文
        if (_chineseLocaleId == null) {
          for (final locale in locales) {
            if (locale.localeId.toLowerCase().contains('zh')) {
              _chineseLocaleId = locale.localeId;
              print('$_tag 找到中文: $_chineseLocaleId');
              break;
            }
          }
        }
        
        // 打印所有可用语言（调试用）
        for (final locale in locales) {
          if (locale.localeId.toLowerCase().contains('zh') || 
              locale.localeId.toLowerCase().contains('en')) {
            print('$_tag Locale: ${locale.localeId} - ${locale.name}');
          }
        }
      }
      
      return _isInitialized;
    } catch (e) {
      print('$_tag 初始化失败: $e');
      return false;
    }
  }

  /// 开始监听
  Future<bool> startListening() async {
    if (!_isInitialized) {
      final ok = await init();
      if (!ok) return false;
    }
    
    _lastResult = '';
    
    try {
      await _speech.listen(
        onResult: _onSpeechResult,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        localeId: _chineseLocaleId ?? 'zh_CN', // 使用找到的中文 locale
        cancelOnError: false,
        partialResults: true,
      );
      
      print('$_tag 开始监听，使用语言: ${_chineseLocaleId ?? "zh_CN"}');
      return true;
    } catch (e) {
      print('$_tag 开始监听失败: $e');
      return false;
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    print('$_tag 识别结果: ${result.recognizedWords}, final: ${result.finalResult}');
    _lastResult = result.recognizedWords;
    
    onResult?.call(result.recognizedWords);
    
    if (result.finalResult) {
      onFinalResult?.call(result.recognizedWords);
    }
  }

  /// 停止监听
  Future<String> stopListening() async {
    await _speech.stop();
    print('$_tag 停止监听，结果: $_lastResult');
    return _lastResult;
  }

  /// 是否正在监听
  bool get isListening => _speech.isListening;

  /// 是否可用
  bool get isAvailable => _isInitialized;

  /// 释放资源
  void dispose() {
    _speech.stop();
  }
}
