import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/album.dart';
import '../models/photo.dart';
import '../providers/album_provider.dart';
import '../providers/settings_provider.dart';
import '../services/photo_service.dart';
import 'photo_detail_screen.dart';

class AlbumScreen extends StatefulWidget {
  final Album album;

  const AlbumScreen({super.key, required this.album});

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen> {
  late Album _currentAlbum;
  List<Photo> _albumPhotos = [];
  bool _isLoadingPhotos = false;

  @override
  void initState() {
    super.initState();
    _currentAlbum = widget.album;
    _loadAlbumPhotos();
  }

  Future<void> _loadAlbumPhotos() async {
    setState(() => _isLoadingPhotos = true);
    final albumProvider = context.read<AlbumProvider>();
    final photos = await albumProvider.getAlbumPhotos(_currentAlbum.id);
    if (!mounted) return;
    setState(() {
      _albumPhotos = photos;
      _isLoadingPhotos = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentAlbum.name),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(20),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${_currentAlbum.rule} · ${_albumPhotos.length}张照片',
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _editAlbum,
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _deleteAlbum,
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 手动添加照片
          FloatingActionButton.small(
            heroTag: 'add_photo',
            onPressed: _addPhotosManually,
            child: const Icon(Icons.add_photo_alternate),
          ),
          const SizedBox(height: 8),
          // 从"未分类"再分类
          FloatingActionButton(
            heroTag: 'reclassify',
            onPressed: _reclassifyFromUnclassified,
            child: const Icon(Icons.auto_fix_high),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoadingPhotos) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('加载照片中...'),
          ],
        ),
      );
    }

    if (_albumPhotos.isEmpty) {
      return _buildEmptyState();
    }

    return _buildPhotoGrid();
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.photo_library_outlined, size: 100, color: Colors.grey[400]),
          const SizedBox(height: 20),
          Text('相册还没有照片', style: TextStyle(fontSize: 24, color: Colors.grey[600])),
          const SizedBox(height: 10),
          Text('点击右下角按钮添加照片', style: TextStyle(fontSize: 16, color: Colors.grey[500])),
        ],
      ),
    );
  }

  Widget _buildPhotoGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: _albumPhotos.length,
      itemBuilder: (context, index) {
        final photo = _albumPhotos[index];
        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PhotoDetailScreen(
                  photo: photo,
                  photos: _albumPhotos,
                  initialIndex: index,
                ),
              ),
            );
          },
          onLongPress: () => _showRemoveOption(photo),
          child: ClipRRect(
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
        );
      },
    );
  }

  // ===== 手动添加照片 =====
  void _addPhotosManually() async {
    final settingsProvider = context.read<SettingsProvider>();

    // 获取未分类照片
    final albumProvider = context.read<AlbumProvider>();
    final unclassified = await albumProvider.getUnclassifiedPhotos(
      settingsProvider: settingsProvider,
    );

    if (!mounted) return;

    if (unclassified.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('没有未分类的照片'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // 打开照片选择页面
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _PhotoPickerScreen(
          photos: unclassified,
          albumName: _currentAlbum.name,
          onSelected: (selectedPhotos) async {
            // 执行分类并记录学习
            final photoIds = selectedPhotos.map((p) => p.id).toList();
            final count = await albumProvider.executeClassification(
              _currentAlbum.id,
              photoIds,
            );

            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('已将 $count 张照片添加到"${_currentAlbum.name}"'),
                backgroundColor: Colors.green,
              ),
            );
            _loadAlbumPhotos();
          },
        ),
      ),
    );
  }

  // ===== 从"未分类"再分类 =====
  void _reclassifyFromUnclassified() async {
    final settingsProvider = context.read<SettingsProvider>();
    final albumProvider = context.read<AlbumProvider>();

    // 显示加载
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Consumer<AlbumProvider>(
              builder: (context, provider, child) {
                return Text(provider.progress.isEmpty ? 'AI分析中...' : provider.progress);
              },
            ),
          ],
        ),
      ),
    );

    // 获取预览
    final previewPhotos = await albumProvider.previewClassification(
      _currentAlbum.name,
      maxPreview: 20,
      settingsProvider: settingsProvider,
    );

    if (!mounted) return;
    Navigator.pop(context); // 关闭加载

    if (previewPhotos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('没有找到适合此相册的未分类照片'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // 显示可勾选的预览
    _showCheckablePreview(previewPhotos);
  }

  // ===== 可勾选的预览对话框 =====
  void _showCheckablePreview(List<Photo> previewPhotos) {
    final selectedIds = <String>{};
    // 默认全选
    selectedIds.addAll(previewPhotos.map((p) => p.id));

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('分类预览 - ${_currentAlbum.name}'),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('AI认为以下照片属于"${_currentAlbum.name}"，可取消勾选：'),
                  const SizedBox(height: 4),
                  Text(
                    '已选择 ${selectedIds.length}/${previewPhotos.length}',
                    style: TextStyle(color: Colors.blue, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 4,
                        mainAxisSpacing: 4,
                      ),
                      itemCount: previewPhotos.length,
                      itemBuilder: (context, index) {
                        final photo = previewPhotos[index];
                        final isSelected = selectedIds.contains(photo.id);

                        return GestureDetector(
                          onTap: () {
                            setDialogState(() {
                              if (isSelected) {
                                selectedIds.remove(photo.id);
                              } else {
                                selectedIds.add(photo.id);
                              }
                            });
                          },
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Image.file(
                                  File(photo.path),
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(color: Colors.grey[300]);
                                  },
                                ),
                              ),
                              // 选中标记
                              Positioned(
                                top: 2,
                                right: 2,
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected ? Colors.blue : Colors.black.withOpacity(0.3),
                                    border: Border.all(color: Colors.white, width: 1.5),
                                  ),
                                  child: isSelected
                                      ? const Icon(Icons.check, color: Colors.white, size: 14)
                                      : null,
                                ),
                              ),
                              // 未选中时半透明遮罩
                              if (!isSelected)
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.4),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: selectedIds.isEmpty
                    ? null
                    : () async {
                        Navigator.pop(context);
                        final photoIds = selectedIds.toList();
                        final count = await context.read<AlbumProvider>().executeClassification(
                              _currentAlbum.id,
                              photoIds,
                            );

                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('已将 $count 张照片分类到"${_currentAlbum.name}"'),
                            backgroundColor: Colors.green,
                          ),
                        );
                        _loadAlbumPhotos();
                      },
                child: Text('确认分类 (${selectedIds.length})'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showRemoveOption(Photo photo) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('照片详情'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PhotoDetailScreen(
                      photo: photo,
                      photos: _albumPhotos,
                      initialIndex: _albumPhotos.indexOf(photo),
                    ),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.remove_circle_outline, color: Colors.red),
              title: const Text('从相册移除', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _removePhotoFromAlbum(photo);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _removePhotoFromAlbum(Photo photo) async {
    final albumProvider = context.read<AlbumProvider>();
    final newPhotoIds = _currentAlbum.photoIds.where((id) => id != photo.id).toList();
    final updatedAlbum = _currentAlbum.copyWith(
      photoIds: newPhotoIds,
      photoCount: newPhotoIds.length,
    );

    await albumProvider.updateAlbum(updatedAlbum);

    setState(() {
      _currentAlbum = updatedAlbum;
      _albumPhotos.removeWhere((p) => p.id == photo.id);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已从相册移除')),
    );
  }

  void _editAlbum() {
    final nameController = TextEditingController(text: _currentAlbum.name);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('编辑相册'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(labelText: '相册名称'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          FilledButton(
            onPressed: () {
              final newName = nameController.text.trim();
              if (newName.isNotEmpty) {
                final updated = _currentAlbum.copyWith(name: newName);
                context.read<AlbumProvider>().updateAlbum(updated);
                setState(() => _currentAlbum = updated);
              }
              Navigator.pop(context);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  void _deleteAlbum() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除相册'),
        content: Text('确定要删除相册"${_currentAlbum.name}"吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          FilledButton(
            onPressed: () {
              context.read<AlbumProvider>().deleteAlbum(_currentAlbum.id);
              Navigator.pop(context);
              Navigator.pop(context);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }
}

// ===== 照片选择页面（手动分类用）=====
class _PhotoPickerScreen extends StatefulWidget {
  final List<Photo> photos;
  final String albumName;
  final ValueChanged<List<Photo>> onSelected;

  const _PhotoPickerScreen({
    required this.photos,
    required this.albumName,
    required this.onSelected,
  });

  @override
  State<_PhotoPickerScreen> createState() => _PhotoPickerScreenState();
}

class _PhotoPickerScreenState extends State<_PhotoPickerScreen> {
  final Set<String> _selectedIds = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('选择照片 → ${widget.albumName}'),
        actions: [
          TextButton(
            onPressed: () {
              if (_selectedIds.length == widget.photos.length) {
                _selectedIds.clear();
              } else {
                _selectedIds.addAll(widget.photos.map((p) => p.id));
              }
              setState(() {});
            },
            child: Text(
              _selectedIds.length == widget.photos.length ? '取消全选' : '全选',
            ),
          ),
        ],
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(4),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
        ),
        itemCount: widget.photos.length,
        itemBuilder: (context, index) {
          final photo = widget.photos[index];
          final isSelected = _selectedIds.contains(photo.id);

          return GestureDetector(
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedIds.remove(photo.id);
                } else {
                  _selectedIds.add(photo.id);
                }
              });
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(photo.path),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(color: Colors.grey[300]);
                    },
                  ),
                ),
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
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _selectedIds.isEmpty
                ? null
                : () {
                    final selected = widget.photos
                        .where((p) => _selectedIds.contains(p.id))
                        .toList();
                    widget.onSelected(selected);
                    Navigator.pop(context);
                  },
            child: Text('添加 ${_selectedIds.length} 张照片'),
          ),
        ),
      ),
    );
  }
}