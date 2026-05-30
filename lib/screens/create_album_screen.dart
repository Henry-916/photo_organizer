import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/album_provider.dart';
import '../providers/settings_provider.dart';

class CreateAlbumScreen extends StatefulWidget {
  const CreateAlbumScreen({super.key});

  @override
  State<CreateAlbumScreen> createState() => _CreateAlbumScreenState();
}

class _CreateAlbumScreenState extends State<CreateAlbumScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _isCreating = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('创建新相册'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '相册名称',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: '输入相册名称，如"美食"、"风景"、"猫咪"',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _createAlbum(),
            ),
            const SizedBox(height: 16),
            Text(
              'AI会根据相册名称自动识别照片内容并分类',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),

            // 显示识别进度
            if (_isCreating) ...[
              const SizedBox(height: 24),
              Consumer<AlbumProvider>(
                builder: (context, albumProvider, child) {
                  return Column(
                    children: [
                      const LinearProgressIndicator(),
                      const SizedBox(height: 8),
                      Text(
                        albumProvider.progress,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  );
                },
              ),
            ],

            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: _isCreating ? null : _createAlbum,
                icon: _isCreating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_fix_high),
                label: Text(_isCreating ? 'AI识别中...' : '创建并自动分类'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _createAlbum() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入相册名称')),
      );
      return;
    }

    setState(() {
      _isCreating = true;
    });

    try {
      final albumProvider = context.read<AlbumProvider>();
      final settingsProvider = context.read<SettingsProvider>();

      // 1. 创建相册
      await albumProvider.createAlbum(name, '内容标签');

      // 2. 获取刚创建的相册
      final albums = albumProvider.albums;
      final newAlbum = albums.lastWhere((a) => a.name == name);

      // 3. AI自动识别并分类（在后台处理）
      await albumProvider.classifyPhotosForAlbum(
        newAlbum.id,
        settingsProvider: settingsProvider,
      );

      // 4. 获取结果
      final updatedAlbum = albumProvider.getAlbumById(newAlbum.id);
      final photoCount = updatedAlbum?.photoCount ?? 0;

      if (!mounted) return;

      // 5. 关闭并显示结果
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('相册"$name"已创建，AI分类了 $photoCount 张照片'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      setState(() {
        _isCreating = false;
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('创建失败：$e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}