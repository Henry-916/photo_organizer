import 'dart:io';
import 'dart:typed_data';
import 'package:photo_manager/photo_manager.dart';
import '../models/photo.dart';

class PhotoService {
  // 请求权限
  static Future<bool> requestPermission() async {
    final permissionState = await PhotoManager.requestPermissionExtend();
    return permissionState == PermissionState.authorized ||
        permissionState == PermissionState.limited;
  }

  // 获取所有相册
  static Future<List<AssetPathEntity>> getAllAlbums() async {
    final albums = await PhotoManager.getAssetPathList(
      type: RequestType.common,
      hasAll: true,
    );
    return albums;
  }

  // 获取相册中的照片数量
  static Future<int> getAlbumPhotoCount(AssetPathEntity album) async {
    try {
      final count = await album.assetCountAsync;
      return count;
    } catch (e) {
      return 0;
    }
  }

  // 获取相册中的照片
  static Future<List<Photo>> getPhotosFromAlbum(
    AssetPathEntity album, {
    int page = 0,
    int pageSize = 50,
  }) async {
    final assets = await album.getAssetListPaged(
      page: page,
      size: pageSize,
    );

    List<Photo> photoList = [];
    for (final asset in assets) {
      final photo = await _convertAssetToPhoto(asset);
      if (photo != null) {
        photoList.add(photo);
      }
    }
    return photoList;
  }

  // 获取所有照片
  static Future<List<Photo>> getAllPhotos({
    int page = 0,
    int pageSize = 50,
  }) async {
    final albums = await getAllAlbums();
    if (albums.isEmpty) return [];

    final allAlbum = albums.firstWhere(
      (album) => album.isAll,
      orElse: () => albums.first,
    );

    return getPhotosFromAlbum(allAlbum, page: page, pageSize: pageSize);
  }

  // 获取照片缩略图字节
  static Future<Uint8List?> getPhotoThumbnail(
    String photoId, {
    int width = 200,
    int height = 200,
  }) async {
    try {
      final asset = await _getAssetById(photoId);
      if (asset == null) return null;

      final thumbnail = await asset.thumbnailDataWithSize(
        ThumbnailSize(width, height),
      );
      return thumbnail;
    } catch (e) {
      return null;
    }
  }

  // 获取照片文件
  static Future<File?> getPhotoFile(String photoId) async {
    try {
      final asset = await _getAssetById(photoId);
      if (asset == null) return null;

      final file = await asset.file;
      return file;
    } catch (e) {
      return null;
    }
  }

  // 获取照片文件路径（字符串）
  static Future<String?> getPhotoFilePath(String photoId) async {
    try {
      final asset = await _getAssetById(photoId);
      if (asset == null) return null;

      final file = await asset.file;
      if (file == null) return null;

      return file.path;
    } catch (e) {
      return null;
    }
  }

  // 获取照片详情
  static Future<Photo?> getPhotoDetails(String photoId) async {
    try {
      final asset = await _getAssetById(photoId);
      if (asset == null) return null;

      return await _convertAssetToPhoto(asset);
    } catch (e) {
      return null;
    }
  }

  // 根据ID获取Asset
  static Future<AssetEntity?> _getAssetById(String photoId) async {
    try {
      return await AssetEntity.fromId(photoId);
    } catch (e) {
      return null;
    }
  }

  // 将AssetEntity转换为Photo模型
  static Future<Photo?> _convertAssetToPhoto(AssetEntity asset) async {
    try {
      // 获取文件
      final file = await asset.file;
      if (file == null) return null;

      final filePath = file.path;

      // 获取图片尺寸
      final width = asset.width;
      final height = asset.height;

      // 获取GPS信息
      double? latitude;
      double? longitude;
      try {
        latitude = asset.latitude;
        longitude = asset.longitude;
      } catch (e) {
        // 某些版本可能不支持
      }

      // 获取时间信息
      DateTime exifDate = asset.createDateTime;
      String? cameraModel = asset.title;

      return Photo(
        id: asset.id,
        path: filePath,
        fileName: asset.title ?? 'unknown',
        createdAt: asset.createDateTime,
        modifiedAt: asset.modifiedDateTime,
        width: width,
        height: height,
        latitude: latitude,
        longitude: longitude,
        cameraModel: cameraModel,
        exifDate: exifDate,
        isExcluded: false,
      );
    } catch (e) {
      return null;
    }
  }

  // 搜索照片（根据文件名）
  static Future<List<Photo>> searchPhotos(String keyword) async {
    final allPhotos = await getAllPhotos(pageSize: 1000);
    return allPhotos.where((photo) {
      return photo.fileName.toLowerCase().contains(keyword.toLowerCase());
    }).toList();
  }

  // 获取最近的照片
  static Future<List<Photo>> getRecentPhotos({int limit = 20}) async {
    final allPhotos = await getAllPhotos(pageSize: limit);
    allPhotos.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return allPhotos.take(limit).toList();
  }
}