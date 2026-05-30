import 'package:flutter/foundation.dart';

class SettingsProvider extends ChangeNotifier {
  // 应用设置
  bool _darkMode = false;
  bool _privacyMode = false;
  int _privacyDays = 7;
  List<String> _excludedFolders = [];
  List<String> _excludedPhotos = [];

  // Getters
  bool get darkMode => _darkMode;
  bool get privacyMode => _privacyMode;
  int get privacyDays => _privacyDays;
  List<String> get excludedFolders => List.unmodifiable(_excludedFolders);
  List<String> get excludedPhotos => List.unmodifiable(_excludedPhotos);

  // 切换深色模式
  void toggleDarkMode() {
    _darkMode = !_darkMode;
    notifyListeners();
  }

  // 切换隐私模式
  void togglePrivacyMode() {
    _privacyMode = !_privacyMode;
    notifyListeners();
  }

  // 设置隐私天数
  void setPrivacyDays(int days) {
    _privacyDays = days;
    notifyListeners();
  }

  // ===== 排除文件夹 =====
  void addExcludedFolder(String folderName) {
    if (!_excludedFolders.contains(folderName)) {
      _excludedFolders.add(folderName);
      notifyListeners();
    }
  }

  void removeExcludedFolder(String folderName) {
    _excludedFolders.remove(folderName);
    notifyListeners();
  }

  // ===== 排除照片 =====
  void addExcludedPhoto(String photoId) {
    if (!_excludedPhotos.contains(photoId)) {
      _excludedPhotos.add(photoId);
      notifyListeners();
    }
  }

  void removeExcludedPhoto(String photoId) {
    _excludedPhotos.remove(photoId);
    notifyListeners();
  }

  void clearExcludedPhotos() {
    _excludedPhotos.clear();
    notifyListeners();
  }

  // ===== 检查是否被排除 =====

  /// 检查照片是否被排除分类
  /// 综合考虑：隐私模式、排除文件夹、排除单张照片
  bool isPhotoExcluded(String photoId, DateTime photoDate, String folderName) {
    // 1. 检查单张照片排除
    if (_excludedPhotos.contains(photoId)) {
      return true;
    }

    // 2. 检查排除文件夹
    if (folderName.isNotEmpty && _excludedFolders.contains(folderName)) {
      return true;
    }

    // 3. 检查隐私模式（排除最近N天）
    if (_privacyMode) {
      final now = DateTime.now();
      final difference = now.difference(photoDate).inDays;
      if (difference <= _privacyDays) {
        return true;
      }
    }

    return false;
  }

  /// 检查照片是否被排除（仅根据文件夹）
  bool isFolderExcluded(String folderName) {
    return _excludedFolders.contains(folderName);
  }

  /// 检查照片是否被排除（仅根据隐私模式）
  bool isExcludedByPrivacy(DateTime photoDate) {
    if (!_privacyMode) return false;

    final now = DateTime.now();
    final difference = now.difference(photoDate).inDays;
    return difference <= _privacyDays;
  }
}