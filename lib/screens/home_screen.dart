import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/album_provider.dart';
import '../providers/settings_provider.dart';
import '../models/album.dart';
import '../models/photo.dart';
import 'album_screen.dart';
import 'create_album_screen.dart';
import 'gallery_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  int _unclassifiedCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AlbumProvider>().loadAlbums();
      _loadUnclassifiedCount();
    });
  }

  Future<void> _loadUnclassifiedCount() async {
    final albumProvider = context.read<AlbumProvider>();
    final settingsProvider = context.read<SettingsProvider>();
    final count = await albumProvider.getUnclassifiedPhotoCount(
      settingsProvider: settingsProvider,
    );
    if (mounted) {
      setState(() => _unclassifiedCount = count);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PhotoSort'),
        centerTitle: true,
      ),
      body: _currentIndex == 0
          ? _AlbumsTab(
              unclassifiedCount: _unclassifiedCount,
              onRefresh: _loadUnclassifiedCount,
            )
          : const SettingsScreen(),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CreateAlbumScreen()),
                ).then((_) => _loadUnclassifiedCount());
              },
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          if (index == 0) _loadUnclassifiedCount();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.album_outlined),
            selectedIcon: Icon(Icons.album),
            label: '相册',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: '设置',
          ),
        ],
      ),
    );
  }
}

class _AlbumsTab extends StatelessWidget {
  final int unclassifiedCount;
  final VoidCallback onRefresh;

  const _AlbumsTab({
    required this.unclassifiedCount,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<AlbumProvider>(
      builder: (context, albumProvider, child) {
        return RefreshIndicator(
          onRefresh: () async {
            await albumProvider.loadAlbums();
            onRefresh();
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ===== 所有照片（固定在顶部）=====
              _buildAllPhotosCard(context),
              const SizedBox(height: 8),

              // ===== 未分类相册 =====
              _buildUnclassifiedCard(context, albumProvider),
              const SizedBox(height: 16),

              // ===== 用户创建的相册 =====
              if (albumProvider.albums.isNotEmpty) ...[
                Text(
                  '我的相册',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                ...albumProvider.albums.map((album) {
                  return _buildAlbumCard(context, album, albumProvider);
                }),
              ],

              if (albumProvider.albums.isEmpty && unclassifiedCount == 0)
                _buildEmptyState(context),
            ],
          ),
        );
      },
    );
  }

  // ===== 所有照片 =====
  Widget _buildAllPhotosCard(BuildContext context) {
    return Card(
      color: Colors.blue[50],
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue[100],
          child: const Icon(Icons.photo_library, color: Colors.blue),
        ),
        title: const Text(
          '所有照片',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: const Text('查看设备中的所有照片'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const GalleryScreen(title: '所有照片'),
            ),
          );
        },
      ),
    );
  }

  // ===== 未分类相册 =====
  Widget _buildUnclassifiedCard(BuildContext context, AlbumProvider provider) {
    return Card(
      color: Colors.orange[50],
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.orange[100],
          child: const Icon(Icons.help_outline, color: Colors.orange),
        ),
        title: const Text(
          '未分类',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('$unclassifiedCount 张照片等待分类'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const GalleryScreen(title: '未分类'),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAlbumCard(
    BuildContext context,
    Album album,
    AlbumProvider provider,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue[100],
          child: const Icon(Icons.album),
        ),
        title: Text(album.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${album.rule} · ${album.photoCount}张照片'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.auto_fix_high, size: 20),
              tooltip: '从"未分类"中分类照片到此相册',
              onPressed: () => _reclassifyAlbum(context, album, provider),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => AlbumScreen(album: album)),
          ).then((_) => onRefresh());
        },
      ),
    );
  }

  // ===== 再分类 =====
  void _reclassifyAlbum(
    BuildContext context,
    Album album,
    AlbumProvider provider,
  ) async {
    final settingsProvider = context.read<SettingsProvider>();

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

    final previewPhotos = await provider.previewClassification(
      album.name,
      maxPreview: 20,
      settingsProvider: settingsProvider,
    );

    if (!context.mounted) return;
    Navigator.pop(context);

    if (previewPhotos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('没有找到适合此相册的未分类照片'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    _showCheckablePreview(context, album, previewPhotos, provider);
  }

  void _showCheckablePreview(
    BuildContext context,
    Album album,
    List<Photo> previewPhotos,
    AlbumProvider provider,
  ) {
    final selectedIds = <String>{};
    selectedIds.addAll(previewPhotos.map((p) => p.id));

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('分类预览 - ${album.name}'),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('AI认为以下照片属于"${album.name}"，可取消勾选：'),
                  const SizedBox(height: 4),
                  Text(
                    '已选择 ${selectedIds.length}/${previewPhotos.length}',
                    style: const TextStyle(color: Colors.blue, fontSize: 13),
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
                        final count = await provider.executeClassification(album.id, photoIds);

                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('已将 $count 张照片分类到"${album.name}"'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                child: Text('确认分类 (${selectedIds.length})'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.photo_library_outlined, size: 100, color: Colors.grey[400]),
          const SizedBox(height: 20),
          Text('还没有相册', style: TextStyle(fontSize: 24, color: Colors.grey[600])),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CreateAlbumScreen()),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('创建第一个相册'),
          ),
        ],
      ),
    );
  }
}