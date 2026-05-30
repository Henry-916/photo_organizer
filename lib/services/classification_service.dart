import 'package:intl/intl.dart';
import '../models/photo.dart';
import '../models/album.dart';
import 'exif_service.dart';

class ClassificationService {
  // 按时间分类照片（按年月）
  static Future<Map<String, List<Photo>>> classifyByTime(List<Photo> photos) async {
    final Map<String, List<Photo>> classifiedPhotos = {};
    
    for (final photo in photos) {
      // 获取照片的实际拍摄日期
      DateTime photoDate;
      if (photo.exifDate != null) {
        photoDate = photo.exifDate!;
      } else {
        photoDate = photo.createdAt;
      }
      
      // 按年月分组：格式"2024年01月"
      final yearMonth = DateFormat('yyyy年MM月').format(photoDate);
      
      if (!classifiedPhotos.containsKey(yearMonth)) {
        classifiedPhotos[yearMonth] = [];
      }
      classifiedPhotos[yearMonth]!.add(photo);
    }
    
    // 按时间排序（最新的在前）
    final sortedKeys = classifiedPhotos.keys.toList()
      ..sort((a, b) => b.compareTo(a));
    
    final sortedMap = <String, List<Photo>>{};
    for (final key in sortedKeys) {
      sortedMap[key] = classifiedPhotos[key]!;
    }
    
    return sortedMap;
  }

  // 按地点分类照片
  static Future<Map<String, List<Photo>>> classifyByLocation(List<Photo> photos) async {
    final Map<String, List<Photo>> classifiedPhotos = {};
    
    for (final photo in photos) {
      String locationKey;
      
      if (photo.latitude != null && photo.longitude != null) {
        // TODO: 反向地理编码，获取地点名称
        // 现在先使用坐标作为标识
        locationKey = '地点 (${photo.latitude!.toStringAsFixed(2)}, ${photo.longitude!.toStringAsFixed(2)})';
      } else {
        locationKey = '未知地点';
      }
      
      if (!classifiedPhotos.containsKey(locationKey)) {
        classifiedPhotos[locationKey] = [];
      }
      classifiedPhotos[locationKey]!.add(photo);
    }
    
    return classifiedPhotos;
  }

  // 按设备分类照片
  static Future<Map<String, List<Photo>>> classifyByDevice(List<Photo> photos) async {
    final Map<String, List<Photo>> classifiedPhotos = {};
    
    for (final photo in photos) {
      final deviceName = photo.cameraModel ?? '未知设备';
      
      if (!classifiedPhotos.containsKey(deviceName)) {
        classifiedPhotos[deviceName] = [];
      }
      classifiedPhotos[deviceName]!.add(photo);
    }
    
    return classifiedPhotos;
  }

  // 根据规则创建相册并分类照片
  static Future<Album> createAlbumWithClassification({
    required String albumName,
    required String ruleType,
    required List<Photo> photos,
  }) async {
    Map<String, List<Photo>> classifiedPhotos;
    
    switch (ruleType) {
      case '时间分类':
        classifiedPhotos = await classifyByTime(photos);
        break;
      case '地点分类':
        classifiedPhotos = await classifyByLocation(photos);
        break;
      case '设备分类':
        classifiedPhotos = await classifyByDevice(photos);
        break;
      default:
        classifiedPhotos = await classifyByTime(photos);
    }
    
    // 创建相册
    final album = Album(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: albumName,
      createdAt: DateTime.now(),
      rule: ruleType,
      photoCount: photos.length,
      photoIds: photos.map((p) => p.id).toList(),
    );
    
    return album;
  }

  // 自动分类照片到现有相册
  static Future<void> classifyPhotosToAlbum({
    required Album album,
    required List<Photo> photos,
  }) async {
    // 根据相册规则分类照片
    Map<String, List<Photo>> classifiedPhotos;
    
    switch (album.rule) {
      case '时间分类':
        classifiedPhotos = await classifyByTime(photos);
        break;
      case '地点分类':
        classifiedPhotos = await classifyByLocation(photos);
        break;
      case '设备分类':
        classifiedPhotos = await classifyByDevice(photos);
        break;
      default:
        classifiedPhotos = await classifyByTime(photos);
    }
    
    // 将分类后的照片ID添加到相册
    List<String> photoIds = [];
    for (final entry in classifiedPhotos.entries) {
      photoIds.addAll(entry.value.map((p) => p.id));
    }
    
    // 更新相册的照片数量
    // TODO: 更新相册数据
  }

  // 根据规则筛选照片
  static Future<List<Photo>> filterPhotosByRule({
    required String ruleType,
    required List<Photo> photos,
    Map<String, dynamic>? parameters,
  }) async {
    List<Photo> filteredPhotos = [];
    
    switch (ruleType) {
      case '时间分类':
        // 筛选最近N天的照片
        final days = parameters?['days'] ?? 30;
        final cutoffDate = DateTime.now().subtract(Duration(days: days));
        filteredPhotos = photos.where((photo) {
          final photoDate = photo.exifDate ?? photo.createdAt;
          return photoDate.isAfter(cutoffDate);
        }).toList();
        break;
        
      case '地点分类':
        // 筛选有GPS信息的照片
        filteredPhotos = photos.where((photo) {
          return photo.latitude != null && photo.longitude != null;
        }).toList();
        break;
        
      case '设备分类':
        // 筛选特定设备的照片
        final deviceModel = parameters?['deviceModel'];
        if (deviceModel != null) {
          filteredPhotos = photos.where((photo) {
            return photo.cameraModel == deviceModel;
          }).toList();
        } else {
          filteredPhotos = photos;
        }
        break;
        
      default:
        filteredPhotos = photos;
    }
    
    return filteredPhotos;
  }
}