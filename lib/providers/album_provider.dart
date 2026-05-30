import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/album.dart';
import '../models/album_adapter.dart';
import '../models/photo.dart';
import '../services/photo_service.dart';
import '../services/tag_recognition_service.dart';
import '../providers/settings_provider.dart';

class AlbumProvider extends ChangeNotifier {
  List<Album> _albums = [];
  bool _isLoading = false;
  String? _error;
  String _progress = '';
  late Box<Album> _albumBox;
  late Box<String> _learningBox; // AI学习记录

  // Getters
  List<Album> get albums => _albums;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get progress => _progress;

  Future<void> initHive() async {
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(AlbumAdapter());
    }
    _albumBox = await Hive.openBox<Album>('albums');
    _learningBox = await Hive.openBox<String>('ai_learning');
  }

  Future<void> loadAlbums() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await initHive();
      _albums = _albumBox.values.toList();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // ===== 未分类相册 =====

  /// 获取所有已分类的照片ID
  Set<String> _getAllClassifiedPhotoIds() {
    Set<String> allClassified = {};
    for (final album in _albums) {
      allClassified.addAll(album.photoIds);
    }
    return allClassified;
  }

  /// 获取未分类的照片
  Future<List<Photo>> getUnclassifiedPhotos({
    SettingsProvider? settingsProvider,
  }) async {
    final hasPermission = await PhotoService.requestPermission();
    if (!hasPermission) return [];

    final allPhotos = await PhotoService.getAllPhotos(pageSize: 1000);
    final classifiedIds = _getAllClassifiedPhotoIds();

    return allPhotos.where((photo) {
      if (classifiedIds.contains(photo.id)) return false;
      if (photo.isExcluded) return false;
      if (settingsProvider != null) {
        if (settingsProvider.isPhotoExcluded(photo.id, photo.createdAt, '')) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  /// 获取未分类照片数量
  Future<int> getUnclassifiedPhotoCount({
    SettingsProvider? settingsProvider,
  }) async {
    final photos = await getUnclassifiedPhotos(settingsProvider: settingsProvider);
    return photos.length;
  }

  // ===== 创建相册 =====

  Future<void> createAlbum(String name, String rule) async {
    try {
      await initHive();

      final newAlbum = Album(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        createdAt: DateTime.now(),
        rule: rule,
        photoCount: 0,
        photoIds: [],
      );

      await _albumBox.put(newAlbum.id, newAlbum);
      _albums = _albumBox.values.toList();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteAlbum(String albumId) async {
    try {
      await initHive();
      await _albumBox.delete(albumId);
      _albums = _albumBox.values.toList();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> updateAlbum(Album updatedAlbum) async {
    try {
      await initHive();
      await _albumBox.put(updatedAlbum.id, updatedAlbum);
      _albums = _albumBox.values.toList();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Album? getAlbumById(String albumId) {
    try {
      return _albums.firstWhere((album) => album.id == albumId);
    } catch (e) {
      return null;
    }
  }

  // ===== 分类预览 =====

  /// 预览分类结果（不实际分类，只返回AI认为匹配的照片）
  Future<List<Photo>> previewClassification(
    String albumName, {
    int maxPreview = 20,
    SettingsProvider? settingsProvider,
  }) async {
    final unclassified = await getUnclassifiedPhotos(settingsProvider: settingsProvider);

    if (unclassified.isEmpty) return [];

    // 只预览前N张，节省API调用
    final previewCount = unclassified.length > maxPreview
        ? maxPreview
        : unclassified.length;

    List<Photo> matched = [];
    for (int i = 0; i < previewCount; i++) {
      _progress = '预览中 ${i + 1}/$previewCount';
      notifyListeners();

      try {
        final belongs = await compute(_classifySinglePhoto, {
          'photoPath': unclassified[i].path,
          'photoId': unclassified[i].id,
          'albumName': albumName,
        });

        if (belongs) {
          matched.add(unclassified[i]);
        }
      } catch (e) {
        // 跳过失败的
      }

      // 每5张暂停一下让UI刷新
      if (i % 5 == 0) {
        await Future.delayed(const Duration(milliseconds: 50));
      }
    }

    _progress = '';
    notifyListeners();
    return matched;
  }

  // ===== 执行分类 =====

  /// 执行分类（从预览结果或重新分类）
  Future<int> executeClassification(
    String albumId,
    List<String> photoIds,
  ) async {
    try {
      final album = getAlbumById(albumId);
      if (album == null) return 0;

      // 合并已有的和新分类的
      final allPhotoIds = [...album.photoIds, ...photoIds];
      // 去重
      final uniqueIds = allPhotoIds.toSet().toList();

      final updatedAlbum = album.copyWith(
        photoCount: uniqueIds.length,
        photoIds: uniqueIds,
      );

      await updateAlbum(updatedAlbum);

      // 保存学习记录
      await _saveLearningRecord(album.name, photoIds, true);

      return photoIds.length;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return 0;
    }
  }

  /// 自动分类（创建相册时）
  Future<void> classifyPhotosForAlbum(
    String albumId, {
    SettingsProvider? settingsProvider,
  }) async {
    try {
      _isLoading = true;
      _progress = '准备中...';
      notifyListeners();

      final album = getAlbumById(albumId);
      if (album == null) {
        _error = '相册不存在';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final unclassified = await getUnclassifiedPhotos(settingsProvider: settingsProvider);

      if (unclassified.isEmpty) {
        _progress = '没有需要分类的照片';
        _isLoading = false;
        notifyListeners();
        return;
      }

      // AI识别
      List<String> matchedIds = [];
      final total = unclassified.length;

      for (int i = 0; i < total; i++) {
        final photo = unclassified[i];
        _progress = 'AI识别中 ${i + 1}/$total';
        notifyListeners();

        try {
          // 获取学习记录作为参考
          final examples = await _getLearningExamples(album.name);

          final belongs = await compute(_classifySinglePhotoWithLearning, {
            'photoPath': photo.path,
            'photoId': photo.id,
            'albumName': album.name,
            'examples': examples,
          });

          if (belongs) {
            matchedIds.add(photo.id);
          }
        } catch (e) {
          print('识别第${i + 1}张失败: $e');
        }

        if (i % 5 == 0) {
          await Future.delayed(const Duration(milliseconds: 50));
        }
      }

      // 执行分类
      await executeClassification(albumId, matchedIds);

      _progress = '分类完成！共${matchedIds.length}张';
      _isLoading = false;
      _progress = '';
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      _progress = '';
      notifyListeners();
    }
  }

  // ===== AI学习 =====

  /// 保存学习记录
  Future<void> _saveLearningRecord(
    String albumName,
    List<String> photoIds,
    bool confirmed,
  ) async {
    if (!confirmed || photoIds.isEmpty) return;

    try {
      final key = 'learning_$albumName';
      final existing = _learningBox.get(key);
      List<Map<String, dynamic>> records = [];

      if (existing != null) {
        records = List<Map<String, dynamic>>.from(jsonDecode(existing));
      }

      // 添加新记录（最多保留50条）
      for (final photoId in photoIds.take(10)) {
        records.add({
          'photoId': photoId,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        });
      }

      // 只保留最近50条
      if (records.length > 50) {
        records = records.sublist(records.length - 50);
      }

      await _learningBox.put(key, jsonEncode(records));
    } catch (e) {
      print('保存学习记录失败: $e');
    }
  }

  /// 获取学习范例（用于AI参考）
  Future<List<String>> _getLearningExamples(String albumName) async {
    try {
      final key = 'learning_$albumName';
      final existing = _learningBox.get(key);
      if (existing == null) return [];

      final records = List<Map<String, dynamic>>.from(jsonDecode(existing));
      return records.map((r) => r['photoId'] as String).toList();
    } catch (e) {
      return [];
    }
  }

  // ===== 获取相册照片 =====

  Future<List<Photo>> getAlbumPhotos(String albumId) async {
    try {
      final album = getAlbumById(albumId);
      if (album == null || album.photoIds.isEmpty) return [];

      List<Photo> photos = [];
      for (final photoId in album.photoIds) {
        final photo = await PhotoService.getPhotoDetails(photoId);
        if (photo != null) {
          photos.add(photo);
        }
      }

      return photos;
    } catch (e) {
      return [];
    }
  }
}

// ===== 后台执行的分类函数 =====

/// 单张照片分类（无学习）
Future<bool> _classifySinglePhoto(Map<String, String> params) async {
  final photoPath = params['photoPath']!;
  final albumName = params['albumName']!;

  final photo = Photo(
    id: params['photoId']!,
    path: photoPath,
    fileName: '',
    createdAt: DateTime.now(),
    modifiedAt: DateTime.now(),
    width: 0,
    height: 0,
  );

  return await TagRecognitionService.doesPhotoBelongToAlbum(photo, albumName);
}

/// 单张照片分类（带学习记录）
Future<bool> _classifySinglePhotoWithLearning(Map<String, dynamic> params) async {
  final photoPath = params['photoPath'] as String;
  final albumName = params['albumName'] as String;
  final examples = List<String>.from(params['examples'] ?? []);

  final photo = Photo(
    id: params['photoId'] as String,
    path: photoPath,
    fileName: '',
    createdAt: DateTime.now(),
    modifiedAt: DateTime.now(),
    width: 0,
    height: 0,
  );

  return await TagRecognitionService.doesPhotoBelongToAlbumWithLearning(
    photo,
    albumName,
    examples,
  );
}