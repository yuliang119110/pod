import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';

/// 录音服务 - 使用流式录音
class RecorderService {
  static const String _tag = '[RECORDER]';

  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  bool _isInitialized = false;
  
  // 流式录音数据
  StreamController<Uint8List>? _streamController;
  final List<int> _audioBuffer = [];

  /// 初始化录音器
  Future<bool> init() async {
    if (_isInitialized) return true;

    try {
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        print('$_tag 麦克风权限被拒绝');
        return false;
      }

      await _recorder.openRecorder();
      _isInitialized = true;
      print('$_tag 录音器初始化成功');
      return true;
    } catch (e) {
      print('$_tag 初始化失败: $e');
      return false;
    }
  }

  /// 开始流式录音
  Future<bool> startRecording() async {
    if (!_isInitialized) {
      final ok = await init();
      if (!ok) return false;
    }

    try {
      _audioBuffer.clear();
      _streamController = StreamController<Uint8List>();
      
      // 监听音频流
      _streamController!.stream.listen((data) {
        _audioBuffer.addAll(data);
      });

      // 使用流式录音，直接获取 PCM 数据
      await _recorder.startRecorder(
        toStream: _streamController!.sink,
        codec: Codec.pcm16,
        sampleRate: 16000,
        numChannels: 1,
      );

      print('$_tag 流式录音已开始');
      return true;
    } catch (e) {
      print('$_tag 开始录音失败: $e');
      return false;
    }
  }

  /// 停止录音并返回音频数据
  Future<Uint8List?> stopRecording() async {
    print('$_tag 停止录音, isRecording: ${_recorder.isRecording}');

    try {
      await _recorder.stopRecorder();
      await _streamController?.close();
      _streamController = null;

      if (_audioBuffer.isEmpty) {
        print('$_tag 录音数据为空');
        return null;
      }

      final data = Uint8List.fromList(_audioBuffer);
      print('$_tag 录音数据大小: ${data.length} bytes');
      
      _audioBuffer.clear();
      return data;
    } catch (e) {
      print('$_tag 停止录音失败: $e');
      return null;
    }
  }

  bool get isRecording => _recorder.isRecording;

  Future<void> dispose() async {
    if (_isInitialized) {
      if (_recorder.isRecording) {
        await _recorder.stopRecorder();
      }
      await _streamController?.close();
      await _recorder.closeRecorder();
      _isInitialized = false;
    }
  }
}
