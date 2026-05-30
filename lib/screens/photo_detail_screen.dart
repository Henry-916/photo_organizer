import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/photo.dart';
import '../services/exif_service.dart';
import '../services/tag_recognition_service.dart';
import '../providers/settings_provider.dart';

class PhotoDetailScreen extends StatefulWidget {
  final Photo photo;
  final List<Photo> photos;
  final int initialIndex;

  const PhotoDetailScreen({
    super.key,
    required this.photo,
    required this.photos,
    required this.initialIndex,
  });

  @override
  State<PhotoDetailScreen> createState() => _PhotoDetailScreenState();
}

class _PhotoDetailScreenState extends State<PhotoDetailScreen> {
  late PageController _pageController;
  late int _currentIndex;
  Map<String, dynamic> _exifData = {};
  bool _isLoadingExif = false;
  String _aiDescription = '';
  bool _isLoadingDescription = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
    _loadExifData();
    _loadAiDescription();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadExifData() async {
    setState(() {
      _isLoadingExif = true;
    });

    final currentPhoto = widget.photos[_currentIndex];
    final exifData = await ExifService.readExif(currentPhoto.path);

    if (!mounted) return;
    setState(() {
      _exifData = exifData;
      _isLoadingExif = false;
    });
  }

  Future<void> _loadAiDescription() async {
    setState(() {
      _isLoadingDescription = true;
      _aiDescription = '';
    });

    final currentPhoto = widget.photos[_currentIndex];
    final description = await TagRecognitionService.describePhoto(currentPhoto);

    if (!mounted) return;
    setState(() {
      _aiDescription = description;
      _isLoadingDescription = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('照片详情'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showDetailSheet,
          ),
          IconButton(
            icon: Icon(
              widget.photos[_currentIndex].isExcluded ? Icons.lock_open : Icons.lock,
            ),
            onPressed: _toggleExclusion,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildPhotoView()),
          _buildBottomInfo(),
        ],
      ),
    );
  }

  Widget _buildPhotoView() {
    return PageView.builder(
      controller: _pageController,
      itemCount: widget.photos.length,
      onPageChanged: (index) {
        setState(() {
          _currentIndex = index;
        });
        _loadExifData();
        _loadAiDescription();
      },
      itemBuilder: (context, index) {
        final photo = widget.photos[index];
        return InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          child: Center(
            child: Image.file(
              File(photo.path),
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey[200],
                  child: const Icon(Icons.broken_image, size: 100, color: Colors.grey),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomInfo() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 页码 + AI描述
          Row(
            children: [
              Text(
                '${_currentIndex + 1} / ${widget.photos.length}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              if (_isLoadingDescription)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (_aiDescription.isNotEmpty)
                Expanded(
                  child: Text(
                    _aiDescription,
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDetailSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.3,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            padding: const EdgeInsets.all(16),
            child: ListView(
              controller: scrollController,
              children: [
                const Text(
                  '照片信息',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),

                // AI描述
                if (_isLoadingDescription)
                  const ListTile(
                    leading: CircularProgressIndicator(),
                    title: Text('AI分析中...'),
                  )
                else if (_aiDescription.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.auto_awesome, color: Colors.purple),
                    title: const Text('AI描述'),
                    subtitle: Text(_aiDescription),
                  ),

                const Divider(),

                // EXIF信息
                if (_exifData.containsKey('dateTime'))
                  _buildInfoItem(Icons.access_time, '拍摄时间', _exifData['dateTime']),

                if (_exifData.containsKey('cameraModel'))
                  _buildInfoItem(Icons.camera_alt, '相机型号', _exifData['cameraModel']),

                if (_exifData.containsKey('cameraMake'))
                  _buildInfoItem(Icons.business, '制造商', _exifData['cameraMake']),

                if (_exifData.containsKey('latitude') && _exifData.containsKey('longitude'))
                  _buildInfoItem(
                    Icons.location_on,
                    'GPS坐标',
                    '${_exifData['latitude']}, ${_exifData['longitude']}',
                  ),

                if (_exifData.containsKey('fNumber'))
                  _buildInfoItem(Icons.lens, '光圈', 'f/${_exifData['fNumber']}'),

                if (_exifData.containsKey('exposureTime'))
                  _buildInfoItem(Icons.timer, '曝光时间', _exifData['exposureTime']),

                if (_exifData.containsKey('iso'))
                  _buildInfoItem(Icons.grain, 'ISO', _exifData['iso']),

                // 文件信息
                const Divider(),
                _buildInfoItem(Icons.photo_size_select_actual, '尺寸',
                    '${widget.photos[_currentIndex].width} × ${widget.photos[_currentIndex].height}'),
                _buildInfoItem(Icons.calendar_today, '修改时间',
                    widget.photos[_currentIndex].modifiedAt.toString().split('.')[0]),

                if (_exifData.isEmpty && _aiDescription.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('暂无详细信息', style: TextStyle(color: Colors.grey)),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: Colors.blue),
      title: Text(label),
      subtitle: Text(value),
      dense: true,
    );
  }

  void _toggleExclusion() {
    final settingsProvider = context.read<SettingsProvider>();
    final currentPhoto = widget.photos[_currentIndex];

    setState(() {
      widget.photos[_currentIndex] = currentPhoto.copyWith(
        isExcluded: !currentPhoto.isExcluded,
      );
    });

    if (currentPhoto.isExcluded) {
      settingsProvider.removeExcludedPhoto(currentPhoto.id);
    } else {
      settingsProvider.addExcludedPhoto(currentPhoto.id);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(currentPhoto.isExcluded ? '已取消排除分类' : '已排除分类'),
      ),
    );
  }
}