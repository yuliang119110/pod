import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pod/app/api/api_config.dart';

/// 百度千帆 LLM API 服务
class LlmApi {
  static const String _tag = '[LLM_API]';

  /// 发送聊天请求
  static Future<String?> chat({
    required String prompt,
    int maxTokens = 2048,
    double temperature = 0.2,
  }) async {
    print('$_tag 开始请求...');
    print('$_tag Prompt长度: ${prompt.length}');
    print('$_tag Model: ${ApiConfig.llmModel}');
    
    try {
      final url = '${ApiConfig.llmBaseUrl}/chat/completions';
      print('$_tag URL: $url');
      
      final body = jsonEncode({
        'model': ApiConfig.llmModel,
        'messages': [
          {'role': 'user', 'content': prompt}
        ],
        'max_tokens': maxTokens,
        'temperature': temperature,
      });
      
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${ApiConfig.llmApiKey}',
        },
        body: body,
      );
      
      print('$_tag Response status: ${response.statusCode}');
      print('$_tag Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices']?[0]?['message']?['content'];
        print('$_tag LLM返回内容: $content');
        return content;
      } else {
        print('$_tag 请求失败: ${response.statusCode}');
        print('$_tag 错误信息: ${response.body}');
        return null;
      }
    } catch (e, stack) {
      print('$_tag 异常: $e');
      print('$_tag Stack: $stack');
      return null;
    }
  }

  /// 根据用户输入筛选章节
  static Future<List<Map<String, dynamic>>?> filterChapters({
    required String userQuery,
    required List<Map<String, dynamic>> allManifests,
  }) async {
    print('$_tag 开始筛选章节...');
    print('$_tag 用户查询: $userQuery');
    print('$_tag 总章节数: ${allManifests.length}');
    
    // 构建 prompt
    final manifestsJson = jsonEncode(allManifests);
    final prompt = '''你是一个智能播客章节筛选助手。

【用户需求】
$userQuery

【可用章节数据】
$manifestsJson

【筛选规则】
1. 严格根据用户需求的语义匹配章节，只选择真正相关的内容
2. 最多返回6个章节，宁缺毋滥
3. 按相关度从高到低排序，最相关的排第一
4. 不要返回重复的章节（相同 dataId + index 的组合只能出现一次）
5. 如果用户需求模糊或没有明确匹配的章节，返回空数组

【返回格式】
纯JSON数组，只包含 dataId 和 index 字段，无任何其他文字：
[{"dataId":"xxx","index":0},{"dataId":"yyy","index":1}]

无相关结果时返回：[]
''';

    final result = await chat(prompt: prompt, maxTokens: 4096);
    if (result == null) return null;
    
    try {
      // 尝试解析 JSON
      String jsonStr = result.trim();
      // 移除可能的 markdown 代码块标记
      if (jsonStr.startsWith('```')) {
        jsonStr = jsonStr.replaceAll(RegExp(r'^```\w*\n?'), '').replaceAll(RegExp(r'\n?```$'), '');
      }
      
      print('$_tag 解析JSON: $jsonStr');
      final List<dynamic> parsed = jsonDecode(jsonStr);
      
      // 去重处理：使用 Set 记录已出现的 dataId+index 组合
      final seen = <String>{};
      final uniqueResults = <Map<String, dynamic>>[];
      
      for (final item in parsed) {
        final map = item as Map<String, dynamic>;
        final key = '${map['dataId']}_${map['index']}';
        if (!seen.contains(key)) {
          seen.add(key);
          uniqueResults.add(map);
        }
      }
      
      print('$_tag 筛选结果数量: ${uniqueResults.length} (去重前: ${parsed.length})');
      return uniqueResults;
    } catch (e) {
      print('$_tag JSON解析失败: $e');
      return null;
    }
  }

  /// 翻译字幕文本（自动检测语言方向）
  static Future<List<String>?> translateSubtitles({
    required List<String> subtitles,
  }) async {
    if (subtitles.isEmpty) return [];
    
    print('$_tag 开始翻译字幕...');
    print('$_tag 字幕数量: ${subtitles.length}');
    
    // 构建带索引的字幕JSON
    final subtitlesWithIndex = <Map<String, dynamic>>[];
    for (int i = 0; i < subtitles.length; i++) {
      subtitlesWithIndex.add({'i': i, 't': subtitles[i]});
    }
    final subtitlesJson = jsonEncode(subtitlesWithIndex);
    
    final prompt = '''你是一个专业翻译助手。

【任务】
翻译以下字幕文本。自动检测语言：
- 如果是英文，翻译成中文
- 如果是中文，翻译成英文

【字幕数据】
$subtitlesJson

【翻译要求】
1. 保持原有语序和分句
2. 翻译要自然流畅，符合目标语言习惯
3. 保留专有名词的原文（如人名、公司名）

【返回格式】
纯JSON数组，每项包含 i(索引) 和 t(翻译后文本)，无任何其他文字：
[{"i":0,"t":"翻译文本1"},{"i":1,"t":"翻译文本2"}]
''';

    final result = await chat(prompt: prompt, maxTokens: 8192, temperature: 0.1);
    if (result == null) return null;
    
    try {
      String jsonStr = result.trim();
      if (jsonStr.startsWith('```')) {
        jsonStr = jsonStr.replaceAll(RegExp(r'^```\w*\n?'), '').replaceAll(RegExp(r'\n?```$'), '');
      }
      
      print('$_tag 解析翻译结果...');
      final List<dynamic> parsed = jsonDecode(jsonStr);
      
      // 按索引重建翻译结果
      final translated = List<String>.filled(subtitles.length, '');
      for (final item in parsed) {
        final map = item as Map<String, dynamic>;
        final idx = map['i'] as int;
        final text = map['t'] as String;
        if (idx >= 0 && idx < translated.length) {
          translated[idx] = text;
        }
      }
      
      // 检查是否有未翻译的项，用原文填充
      for (int i = 0; i < translated.length; i++) {
        if (translated[i].isEmpty) {
          translated[i] = subtitles[i];
        }
      }
      
      print('$_tag 翻译完成: ${translated.length} 条');
      return translated;
    } catch (e) {
      print('$_tag 翻译结果解析失败: $e');
      return null;
    }
  }
}
