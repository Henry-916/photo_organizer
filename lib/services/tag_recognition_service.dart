import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/photo.dart';
import '../config/app_config.dart';

class TagRecognitionService {
  static final Map<String, bool> _cache = {};

  /// 判断一张照片是否属于某个相册
  static Future<bool> doesPhotoBelongToAlbum(Photo photo, String albumName) async {
    final cacheKey = '${photo.id}_$albumName';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    try {
      final file = File(photo.path);
      if (!await file.exists()) return false;

      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);

      final belongs = await _callDashscopeAPI(base64Image, albumName, []);

      _cache[cacheKey] = belongs;
      return belongs;
    } catch (e) {
      print('AI识别失败: $e');
      return false;
    }
  }

  /// 判断一张照片是否属于某个相册（带学习记录）
  static Future<bool> doesPhotoBelongToAlbumWithLearning(
    Photo photo,
    String albumName,
    List<String> examplePhotoIds,
  ) async {
    final cacheKey = '${photo.id}_$albumName';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    try {
      final file = File(photo.path);
      if (!await file.exists()) return false;

      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);

      final belongs = await _callDashscopeAPI(base64Image, albumName, examplePhotoIds);

      _cache[cacheKey] = belongs;
      return belongs;
    } catch (e) {
      print('AI识别失败: $e');
      return false;
    }
  }

  /// 调用阿里云百炼API
  static Future<bool> _callDashscopeAPI(
    String base64Image,
    String albumName,
    List<String> examplePhotoIds,
  ) async {
    final url = Uri.parse('${AppConfig.dashscopeBaseUrl}/chat/completions');

    // 构建prompt
    String prompt = '这张照片是否适合放在"$albumName"相册中？只回答"是"或"否"。';

    // 如果有学习记录，添加参考信息
    if (examplePhotoIds.isNotEmpty) {
      prompt += '\n\n参考：之前用户确认过 ${examplePhotoIds.length} 张类似的适合放在这个相册。';
    }

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${AppConfig.dashscopeApiKey}',
      },
      body: jsonEncode({
        'model': AppConfig.visionModel,
        'messages': [
          {
            'role': 'user',
            'content': [
              {
                'type': 'image_url',
                'image_url': {
                  'url': 'data:image/jpeg;base64,$base64Image',
                },
              },
              {
                'type': 'text',
                'text': prompt,
              },
            ],
          },
        ],
        'max_tokens': 10,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final content = data['choices'][0]['message']['content'] as String;
      return content.trim().contains('是');
    } else {
      print('API调用失败: ${response.statusCode}');
      return false;
    }
  }

  /// 获取照片的描述信息（用于详情展示）
  static Future<String> describePhoto(Photo photo) async {
    try {
      final file = File(photo.path);
      if (!await file.exists()) return '无法读取照片';

      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);

      final url = Uri.parse('${AppConfig.dashscopeBaseUrl}/chat/completions');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${AppConfig.dashscopeApiKey}',
        },
        body: jsonEncode({
          'model': AppConfig.visionModel,
          'messages': [
            {
              'role': 'user',
              'content': [
                {
                  'type': 'image_url',
                  'image_url': {
                    'url': 'data:image/jpeg;base64,$base64Image',
                  },
                },
                {
                  'type': 'text',
                  'text': '请用中文简短描述这张照片的内容，20字以内。',
                },
              ],
            },
          ],
          'max_tokens': 50,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'] as String;
      }
    } catch (e) {
      print('描述照片失败: $e');
    }

    return '暂无描述';
  }
}