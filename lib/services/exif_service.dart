import 'dart:io';
import 'package:exif/exif.dart';
import '../models/photo.dart';

class ExifService {
  // 读取照片的EXIF信息
  static Future<Map<String, dynamic>> readExif(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return {};
      }

      final bytes = await file.readAsBytes();
      final exifData = await readExifFromBytes(bytes);
      
      return _parseExifData(exifData);
    } catch (e) {
      return {};
    }
  }

  // 解析EXIF数据
  static Map<String, dynamic> _parseExifData(Map<String, IfdTag> exifData) {
    final result = <String, dynamic>{};

    // 拍摄时间
    if (exifData.containsKey('EXIF DateTimeOriginal')) {
      result['dateTime'] = exifData['EXIF DateTimeOriginal'].toString();
    } else if (exifData.containsKey('Image DateTime')) {
      result['dateTime'] = exifData['Image DateTime'].toString();
    }

    // 相机型号
    if (exifData.containsKey('Image Model')) {
      result['cameraModel'] = exifData['Image Model'].toString();
    }

    // 相机制造商
    if (exifData.containsKey('Image Make')) {
      result['cameraMake'] = exifData['Image Make'].toString();
    }

    // GPS信息
    if (exifData.containsKey('GPS GPSLatitude') &&
        exifData.containsKey('GPS GPSLongitude')) {
      final latitude = _convertGpsToDecimal(
        exifData['GPS GPSLatitude'],
        exifData['GPS GPSLatitudeRef'],
      );
      final longitude = _convertGpsToDecimal(
        exifData['GPS GPSLongitude'],
        exifData['GPS GPSLongitudeRef'],
      );
      
      if (latitude != null && longitude != null) {
        result['latitude'] = latitude;
        result['longitude'] = longitude;
      }
    }

    // 图片尺寸
    if (exifData.containsKey('EXIF ExifImageWidth')) {
      result['width'] = exifData['EXIF ExifImageWidth'].toString();
    }
    if (exifData.containsKey('EXIF ExifImageLength')) {
      result['height'] = exifData['EXIF ExifImageLength'].toString();
    }

    // 光圈
    if (exifData.containsKey('EXIF FNumber')) {
      result['fNumber'] = exifData['EXIF FNumber'].toString();
    }

    // 曝光时间
    if (exifData.containsKey('EXIF ExposureTime')) {
      result['exposureTime'] = exifData['EXIF ExposureTime'].toString();
    }

    // ISO
    if (exifData.containsKey('EXIF ISOSpeedRatings')) {
      result['iso'] = exifData['EXIF ISOSpeedRatings'].toString();
    }

    return result;
  }

  // 将GPS坐标转换为十进制
  static double? _convertGpsToDecimal(IfdTag? coordinate, IfdTag? reference) {
    if (coordinate == null || reference == null) return null;

    try {
      final values = coordinate.values.toList();
      if (values.length < 3) return null;

      final degrees = values[0].toDouble();
      final minutes = values[1].toDouble();
      final seconds = values[2].toDouble();

      double decimal = degrees + (minutes / 60) + (seconds / 3600);

      // 如果是南纬或西经，转换为负数
      if (reference.toString() == 'S' || reference.toString() == 'W') {
        decimal = -decimal;
      }

      return decimal;
    } catch (e) {
      return null;
    }
  }

  // 从Photo对象读取EXIF信息
  static Future<Photo> enrichPhotoWithExif(Photo photo) async {
    try {
      final exifData = await readExif(photo.path);
      
      if (exifData.isEmpty) return photo;

      DateTime? exifDate;
      if (exifData.containsKey('dateTime')) {
        exifDate = DateTime.tryParse(exifData['dateTime']);
      }

      return photo.copyWith(
        exifDate: exifDate,
        latitude: exifData['latitude'] as double?,
        longitude: exifData['longitude'] as double?,
        cameraModel: exifData['cameraModel'] as String?,
      );
    } catch (e) {
      return photo;
    }
  }

  // 批量读取EXIF信息
  static Future<List<Photo>> enrichPhotosWithExif(List<Photo> photos) async {
    List<Photo> enrichedPhotos = [];
    
    for (final photo in photos) {
      final enrichedPhoto = await enrichPhotoWithExif(photo);
      enrichedPhotos.add(enrichedPhoto);
    }
    
    return enrichedPhotos;
  }

  // 获取照片的拍摄日期（优先使用EXIF，否则使用文件日期）
  static Future<DateTime> getPhotoDate(String filePath) async {
    try {
      final exifData = await readExif(filePath);
      
      if (exifData.containsKey('dateTime')) {
        final date = DateTime.tryParse(exifData['dateTime']);
        if (date != null) return date;
      }
      
      // 如果没有EXIF日期，使用文件修改时间
      final file = File(filePath);
      return await file.lastModified();
    } catch (e) {
      return DateTime.now();
    }
  }
}