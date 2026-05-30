import 'dart:io';
import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:provider/provider.dart';

import '../services/photo_service.dart';
import '../models/photo.dart';
import '../providers/album_provider.dart';
import '../providers/settings_provider.dart';
import 'photo_detail_screen.dart';

class GalleryScreen extends StatefulWidget {
  final String title;

  const GalleryScreen({super.key, this.title = '所有照片'});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  List<AssetPathEntity> _albums = [];
  AssetPathEntity? _selectedAlbum;
  List<Photo> _photos = [];
  bool _isLoading = true;
  bool _hasPermission = false;
  int _currentPage = 0;
  final int _pageSize = 50;
  bool _hasMore = true;

  // 多选模式
  bool _isMultiSelectMode = false;
  final Set<String> _selectedPhotoIds = {};

  @override
  void initState() {
    super.initState();
    _initGallery();
  }

  Future<void> _initGallery() async {
    _hasPermission = await PhotoService.requestPermission();

    if (_hasPermission) {
      _albums = await PhotoService.getAllAlbums();

      if (_albums.isNotEmpty) {
        _selectedAlbum = _albums.firstWhere(
          (album) => album.isAll,
          orElse: () => _albums.first,
        );

        await _loadPhotos();
      }
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _loadPhotos() async {
    if (_selectedAlbum == null) return;

    final newPhotos = await PhotoService.getPhotosFromAlbum(
      _selectedAlbum!,
      page: _currentPage,
      pageSize: _pageSize,
    );

    setState(() {
      if (_currentPage == 0) {
        _photos = newPhotos;
      } else {
        _photos.addAll(newPhotos);
      }
      _hasMore = newPhotos.length == _pageSize;
    });
  }

  Future<void> _refreshPhotos() async {
    setState(() {
      _currentPage = 0;
      _hasMore = true;
    });
    await _loadPhotos();
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasPermission) {
      return _buildPermissionDenied();
    }

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      body: Column(
        children: [
          _buildAlbumSelector(),
          if (_isMultiSelectMode) _buildMultiSelectBar(),
          Expanded(child: _buildPhotoGrid()),
        ],
      ),
    );
  }

  Widget _buildPermissionDenied() {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_library_outlined, size: 100, color: Colors.grey[400]),
            const SizedBox(height: 20),
            Text('需要相册访问权限', style: TextStyle(fontSize: 24, color: Colors.grey[600])),
            const SizedBox(height: 10),
            Text('请在设置中允许PhotoSort访问您的相册', style: TextStyle(fontSize: 16, color: Colors.grey[500])),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await PhotoManager.openSetting();
              },
              child: const Text('打开设置'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlbumSelector() {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _albums.length,
        itemBuilder: (context, index) {
          final album = _albums[index];
          final isSelected = _selectedAlbum?.id == album.id;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(album.name),
              selected: isSelected,
              onSelected: (selected) {
                if (_isMultiSelectMode) return;
                setState(() {
                  _selectedAlbum = album;
                  _currentPage = 0;
                  _photos = [];
                });
                _loadPhotos();
              },
            ),
          );
        },
      ),
    );
  }

  // ===== 多选模式顶部栏 =====
  Widget _buildMultiSelectBar() {
    return Container(
      color: Colors.blue[50],
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: _exitMultiSelectMode,
          ),
          Expanded(
            child: Text(
              '已选择 ${_selectedPhotoIds.length} 张照片',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            onPressed: _selectAll,
            child: const Text('全选'),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoGrid() {
    if (_photos.isEmpty) {
      return const Center(child: Text('没有找到照片'));
    }

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _refreshPhotos,
          child: GridView.builder(
            padding: const EdgeInsets.all(4),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
            ),
            itemCount: _photos.length + (_hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == _photos.length) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _loadMore();
                });
                return const Center(child: CircularProgressIndicator());
              }

              final photo = _photos[index];
              return _buildPhotoItem(photo);
            },
          ),
        ),

        // 多选模式底部操作栏
        if (_isMultiSelectMode)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _selectedPhotoIds.isEmpty ? null : _batchExclude,
                        icon: const Icon(Icons.lock),
                        label: const Text('排除分类'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.orange,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _selectedPhotoIds.isEmpty ? null : _batchUnexclude,
                        icon: const Icon(Icons.lock_open),
                        label: const Text('取消排除'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _loadMore() {
    if (!_hasMore || _isLoading) return;
    _currentPage++;
    _loadPhotos();
  }

  Widget _buildPhotoItem(Photo photo) {
    final isSelected = _selectedPhotoIds.contains(photo.id);

    return GestureDetector(
      // 单击：多选模式下切换选择，否则打开详情
      onTap: () {
        if (_isMultiSelectMode) {
          _toggleSelection(photo.id);
        } else {
          _openPhotoDetail(photo);
        }
      },
      // 长按：进入多选模式
      onLongPress: () {
        if (!_isMultiSelectMode) {
          _enterMultiSelectMode(photo.id);
        } else {
          _toggleSelection(photo.id);
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 照片
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(photo.path),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey[300],
                  child: const Icon(Icons.broken_image, color: Colors.grey),
                );
              },
            ),
          ),

          // 排除标记（非多选模式下显示）
          if (!_isMultiSelectMode && photo.isExcluded)
            Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Icon(Icons.lock, color: Colors.white, size: 30),
              ),
            ),

          // 多选模式：选择框
          if (_isMultiSelectMode)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? Colors.blue : Colors.black.withOpacity(0.3),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: isSelected
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : null,
              ),
            ),

          // 多选模式：整体选中高亮
          if (_isMultiSelectMode && isSelected)
            Container(
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue, width: 2),
              ),
            ),
        ],
      ),
    );
  }

  // ===== 多选模式操作 =====

  void _enterMultiSelectMode(String photoId) {
    setState(() {
      _isMultiSelectMode = true;
      _selectedPhotoIds.clear();
      _selectedPhotoIds.add(photoId);
    });
  }

  void _exitMultiSelectMode() {
    setState(() {
      _isMultiSelectMode = false;
      _selectedPhotoIds.clear();
    });
  }

  void _toggleSelection(String photoId) {
    setState(() {
      if (_selectedPhotoIds.contains(photoId)) {
        _selectedPhotoIds.remove(photoId);
        // 如果没有选中的照片了，退出多选模式
        if (_selectedPhotoIds.isEmpty) {
          _isMultiSelectMode = false;
        }
      } else {
        _selectedPhotoIds.add(photoId);
      }
    });
  }

  void _selectAll() {
    setState(() {
      if (_selectedPhotoIds.length == _photos.length) {
        // 已全选，取消全选
        _selectedPhotoIds.clear();
      } else {
        // 全选
        _selectedPhotoIds.addAll(_photos.map((p) => p.id));
      }
    });
  }

  // ===== 批量排除 =====
  void _batchExclude() {
    if (_selectedPhotoIds.isEmpty) return;

    final settingsProvider = context.read<SettingsProvider>();

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.lock),
              title: Text('排除选中的 ${_selectedPhotoIds.length} 张照片'),
              onTap: () {
                Navigator.pop(context);
                _executeBatchExclude(settingsProvider);
              },
            ),
            ListTile(
              leading: const Icon(Icons.lock_open),
              title: Text('取消排除选中的 ${_selectedPhotoIds.length} 张照片'),
              onTap: () {
                Navigator.pop(context);
                _executeBatchUnexclude(settingsProvider);
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.cancel),
              title: const Text('取消'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _batchUnexclude() {
    if (_selectedPhotoIds.isEmpty) return;

    final settingsProvider = context.read<SettingsProvider>();

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.lock_open),
              title: Text('取消排除选中的 ${_selectedPhotoIds.length} 张照片'),
              onTap: () {
                Navigator.pop(context);
                _executeBatchUnexclude(settingsProvider);
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.cancel),
              title: const Text('取消'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _executeBatchExclude(SettingsProvider settings) {
    int count = 0;
    setState(() {
      for (final photoId in _selectedPhotoIds) {
        final index = _photos.indexWhere((p) => p.id == photoId);
        if (index != -1 && !_photos[index].isExcluded) {
          _photos[index] = _photos[index].copyWith(isExcluded: true);
          settings.addExcludedPhoto(photoId);
          count++;
        }
      }
    });

    _exitMultiSelectMode();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已排除 $count 张照片'), backgroundColor: Colors.orange),
    );
  }

  void _executeBatchUnexclude(SettingsProvider settings) {
    int count = 0;
    setState(() {
      for (final photoId in _selectedPhotoIds) {
        final index = _photos.indexWhere((p) => p.id == photoId);
        if (index != -1 && _photos[index].isExcluded) {
          _photos[index] = _photos[index].copyWith(isExcluded: false);
          settings.removeExcludedPhoto(photoId);
          count++;
        }
      }
    });

    _exitMultiSelectMode();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已取消排除 $count 张照片'), backgroundColor: Colors.green),
    );
  }

  void _openPhotoDetail(Photo photo) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PhotoDetailScreen(
          photo: photo,
          photos: _photos,
          initialIndex: _photos.indexOf(photo),
        ),
      ),
    );
  }
}