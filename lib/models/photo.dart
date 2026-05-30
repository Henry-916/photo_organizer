class Photo {
  final String id;
  final String path;
  final String fileName;
  final DateTime createdAt;
  final DateTime modifiedAt;
  final int width;
  final int height;
  final double? latitude;
  final double? longitude;
  final String? cameraModel;
  final DateTime? exifDate;
  final List<String> tags; // 内容标签：猫、风景、食物等
  final bool isExcluded; // 是否排除分类

  Photo({
    required this.id,
    required this.path,
    required this.fileName,
    required this.createdAt,
    required this.modifiedAt,
    required this.width,
    required this.height,
    this.latitude,
    this.longitude,
    this.cameraModel,
    this.exifDate,
    this.tags = const [],
    this.isExcluded = false,
  });

  // 从JSON创建Photo
  factory Photo.fromJson(Map<String, dynamic> json) {
    return Photo(
      id: json['id'] as String,
      path: json['path'] as String,
      fileName: json['fileName'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      modifiedAt: DateTime.parse(json['modifiedAt'] as String),
      width: json['width'] as int,
      height: json['height'] as int,
      latitude: json['latitude'] as double?,
      longitude: json['longitude'] as double?,
      cameraModel: json['cameraModel'] as String?,
      exifDate: json['exifDate'] != null 
          ? DateTime.parse(json['exifDate'] as String) 
          : null,
      tags: List<String>.from(json['tags'] ?? []),
      isExcluded: json['isExcluded'] as bool? ?? false,
    );
  }

  // 转换为JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'path': path,
      'fileName': fileName,
      'createdAt': createdAt.toIso8601String(),
      'modifiedAt': modifiedAt.toIso8601String(),
      'width': width,
      'height': height,
      'latitude': latitude,
      'longitude': longitude,
      'cameraModel': cameraModel,
      'exifDate': exifDate?.toIso8601String(),
      'tags': tags,
      'isExcluded': isExcluded,
    };
  }

  // 复制并修改
  Photo copyWith({
    String? id,
    String? path,
    String? fileName,
    DateTime? createdAt,
    DateTime? modifiedAt,
    int? width,
    int? height,
    double? latitude,
    double? longitude,
    String? cameraModel,
    DateTime? exifDate,
    List<String>? tags,
    bool? isExcluded,
  }) {
    return Photo(
      id: id ?? this.id,
      path: path ?? this.path,
      fileName: fileName ?? this.fileName,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      width: width ?? this.width,
      height: height ?? this.height,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      cameraModel: cameraModel ?? this.cameraModel,
      exifDate: exifDate ?? this.exifDate,
      tags: tags ?? this.tags,
      isExcluded: isExcluded ?? this.isExcluded,
    );
  }

  // 获取EXIF日期（优先使用exifDate，否则使用createdAt）
  DateTime get displayDate => exifDate ?? createdAt;

  // 获取文件扩展名
  String get extension => fileName.split('.').last.toLowerCase();

  // 是否为图片
  bool get isImage => ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(extension);

  // 是否为视频
  bool get isVideo => ['mp4', 'mov', 'avi', 'mkv'].contains(extension);

  @override
  String toString() {
    return 'Photo(id: $id, fileName: $fileName, createdAt: $createdAt, width: $width, height: $height)';
  }
}