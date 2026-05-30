class Album {
  final String id;
  final String name;
  final DateTime createdAt;
  final String rule; // 规则类型：时间分类、内容标签、地点分类、设备分类
  final int photoCount;
  final List<String> photoIds;
  final List<String> tags; // 内容标签规则使用的标签列表

  Album({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.rule,
    this.photoCount = 0,
    this.photoIds = const [],
    this.tags = const [],
  });

  // 从JSON创建Album
  factory Album.fromJson(Map<String, dynamic> json) {
    return Album(
      id: json['id'] as String,
      name: json['name'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      rule: json['rule'] as String,
      photoCount: json['photoCount'] as int? ?? 0,
      photoIds: List<String>.from(json['photoIds'] ?? []),
      tags: List<String>.from(json['tags'] ?? []),
    );
  }

  // 转换为JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'createdAt': createdAt.toIso8601String(),
      'rule': rule,
      'photoCount': photoCount,
      'photoIds': photoIds,
      'tags': tags,
    };
  }

  // 复制并修改
  Album copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    String? rule,
    int? photoCount,
    List<String>? photoIds,
    List<String>? tags,
  }) {
    return Album(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      rule: rule ?? this.rule,
      photoCount: photoCount ?? this.photoCount,
      photoIds: photoIds ?? this.photoIds,
      tags: tags ?? this.tags,
    );
  }

  @override
  String toString() {
    return 'Album(id: $id, name: $name, rule: $rule, photoCount: $photoCount, tags: $tags)';
  }
}