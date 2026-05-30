import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, child) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ===== 隐私模式 =====
            _buildSectionHeader('隐私模式'),
            SwitchListTile(
              title: const Text('开启隐私保护'),
              subtitle: Text(
                settings.privacyMode
                    ? '已开启，排除最近${settings.privacyDays}天的照片'
                    : '关闭，所有照片都参与分类',
              ),
              value: settings.privacyMode,
              onChanged: (value) {
                settings.togglePrivacyMode();
              },
            ),

            if (settings.privacyMode)
              ListTile(
                title: const Text('排除天数'),
                subtitle: Text('排除最近${settings.privacyDays}天拍摄的照片'),
                trailing: DropdownButton<int>(
                  value: settings.privacyDays,
                  underline: const SizedBox(),
                  onChanged: (value) {
                    if (value != null) {
                      settings.setPrivacyDays(value);
                    }
                  },
                  items: [1, 3, 7, 14, 30].map((days) {
                    return DropdownMenuItem<int>(
                      value: days,
                      child: Text('$days天'),
                    );
                  }).toList(),
                ),
              ),

            const Divider(height: 32),

            // ===== 排除文件夹 =====
            _buildSectionHeader('排除文件夹'),
            if (settings.excludedFolders.isEmpty)
              ListTile(
                leading: Icon(Icons.folder_off, color: Colors.grey[400]),
                title: Text(
                  '没有排除的文件夹',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                subtitle: const Text('点击下方按钮添加'),
              )
            else
              ...settings.excludedFolders.map((folder) {
                return ListTile(
                  leading: const Icon(Icons.folder),
                  title: Text(folder),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () {
                      settings.removeExcludedFolder(folder);
                    },
                  ),
                );
              }),

            FilledButton.tonalIcon(
              onPressed: () => _addExcludedFolder(context, settings),
              icon: const Icon(Icons.add),
              label: const Text('添加排除文件夹'),
            ),

            const Divider(height: 32),

            // ===== 排除照片 =====
            _buildSectionHeader('排除照片'),
            if (settings.excludedPhotos.isEmpty)
              ListTile(
                leading: Icon(Icons.photo_library_outlined, color: Colors.grey[400]),
                title: Text(
                  '没有排除的照片',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                subtitle: const Text('在"所有照片"页面长按照片可排除'),
              )
            else
              Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text('已排除 ${settings.excludedPhotos.length} 张照片'),
                    trailing: TextButton(
                      onPressed: () {
                        settings.clearExcludedPhotos();
                      },
                      child: const Text('清空', style: TextStyle(color: Colors.red)),
                    ),
                  ),
                ],
              ),

            const Divider(height: 32),

            // ===== 关于 =====
            _buildSectionHeader('关于'),
            ListTile(
              title: const Text('PhotoSort'),
              subtitle: const Text('v1.0.0 · 智能相册分类助手'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      ),
    );
  }

  void _addExcludedFolder(BuildContext context, SettingsProvider settings) {
    // 模拟几个常见的排除文件夹
    final List<String> commonFolders = [
      'Screenshots',
      'Download',
      'WhatsApp',
      'WeChat',
      'Camera',
      'DCIM',
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('添加排除文件夹'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('选择要排除的文件夹：'),
            const SizedBox(height: 8),
            ...commonFolders.map((folder) {
              final isExcluded = settings.excludedFolders.contains(folder);
              return ListTile(
                leading: Icon(
                  isExcluded ? Icons.check_box : Icons.check_box_outline_blank,
                  color: isExcluded ? Colors.blue : null,
                ),
                title: Text(folder),
                dense: true,
                onTap: () {
                  if (isExcluded) {
                    settings.removeExcludedFolder(folder);
                  } else {
                    settings.addExcludedFolder(folder);
                  }
                },
              );
            }),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('完成'),
          ),
        ],
      ),
    );
  }
}