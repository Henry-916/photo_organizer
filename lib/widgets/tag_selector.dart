import 'package:flutter/material.dart';

class TagSelector extends StatelessWidget {
  final List<String> selectedTags;
  final ValueChanged<List<String>> onTagsChanged;

  const TagSelector({
    super.key,
    required this.selectedTags,
    required this.onTagsChanged,
  });

  // 预定义的标签分类
  static const Map<String, List<String>> tagCategories = {
    '场景': ['风景', '城市', '海滩', '山川', '森林', '沙漠', '雪景', '夜景', '日出', '日落'],
    '人物': ['自拍', '合照', '人像', '儿童', '老人', '情侣'],
    '动物': ['猫', '狗', '鸟', '鱼', '马', '兔子', '仓鼠'],
    '食物': ['美食', '水果', '蔬菜', '甜点', '饮料', '早餐', '午餐', '晚餐'],
    '物品': ['汽车', '建筑', '花卉', '艺术', '电子产品', '书籍', '衣服'],
    '活动': ['旅行', '运动', '派对', '节日', '婚礼', '生日'],
    '天气': ['晴天', '雨天', '雪天', '多云', '雾天'],
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '选择要识别的标签',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'App会自动识别照片内容，把包含这些标签的照片分到相册里',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 16),
        ...tagCategories.entries.map((entry) {
          return _buildCategory(entry.key, entry.value);
        }),
      ],
    );
  }

  Widget _buildCategory(String categoryName, List<String> tags) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            categoryName,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: tags.map((tag) {
              final isSelected = selectedTags.contains(tag);
              return FilterChip(
                label: Text(tag),
                selected: isSelected,
                onSelected: (selected) {
                  final newTags = List<String>.from(selectedTags);
                  if (selected) {
                    newTags.add(tag);
                  } else {
                    newTags.remove(tag);
                  }
                  onTagsChanged(newTags);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}