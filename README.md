# 📸 PhotoSort - 智能相册分类助手

一款基于AI的Android相册自动分类应用。只需输入相册名称，AI自动识别照片内容并分类。

## ✨ 功能特点

- 🤖 **AI智能分类** - 输入相册名称，AI自动识别照片内容并分类
- 🔒 **隐私保护** - 支持排除文件夹、排除最近N天、批量排除照片
- 👁️ **分类预览** - AI先展示分类结果，用户确认后再执行
- 📝 **手动分类** - 支持手动选择照片添加到相册
- 🧠 **AI学习** - 记录用户分类习惯，越用越准
- 📊 **EXIF信息** - 显示照片拍摄时间、设备、GPS等详细信息
- 🎯 **一键再分类** - 从"未分类"中自动分类到已有相册

## 📱 界面预览

| 相册列表 | 分类预览 | 照片详情 |
|:---:|:---:|:---:|
| 📋 相册管理 | 🤖 AI预览 | 📊 EXIF信息 |

## 🛠️ 技术栈

| 技术 | 用途 |
|------|------|
| **Flutter 3.x** | 跨平台UI框架 |
| **Dart** | 开发语言 |
| **photo_manager** | 相册访问 |
| **Hive** | 本地数据存储 |
| **Provider** | 状态管理 |
| **阿里云百炼** | AI视觉识别 (qwen-vl-plus) |

## 🚀 快速开始

### 环境要求
- Flutter SDK 3.x
- Android Studio / VS Code
- Android SDK

### 安装步骤

1. **克隆项目**
```bash
git clone https://github.com/your-username/photo_organizer.git
cd photo_organizer
```

2. **安装依赖**
```bash
flutter pub get
```

3. **配置API Key**

编辑 `lib/config/app_config.dart`，填入你的阿里云百炼API Key：
```dart
static const String dashscopeApiKey = 'your-api-key-here';
```

4. **运行项目**
```bash
flutter run
```

## 📂 项目结构

```
lib/
├── main.dart                    # 应用入口
├── config/
│   └── app_config.dart          # API配置
├── models/
│   ├── album.dart               # 相册模型
│   ├── album_adapter.dart       # Hive适配器
│   └── photo.dart               # 照片模型
├── providers/
│   ├── album_provider.dart      # 相册状态管理
│   └── settings_provider.dart   # 设置管理
├── screens/
│   ├── home_screen.dart         # 主页
│   ├── gallery_screen.dart      # 所有照片
│   ├── album_screen.dart        # 相册详情
│   ├── create_album_screen.dart # 创建相册
│   ├── photo_detail_screen.dart # 照片详情
│   └── settings_screen.dart     # 设置页面
├── services/
│   ├── photo_service.dart       # 相册访问服务
│   ├── exif_service.dart        # EXIF读取服务
│   ├── classification_service.dart # 分类服务
│   └── tag_recognition_service.dart # AI识别服务
└── widgets/
    └── tag_selector.dart        # 标签选择器
```

## 🔑 API Key 获取

本项目使用阿里云百炼视觉模型进行照片识别。

1. 访问 [阿里云百炼控制台](https://bailian.console.aliyun.com/)
2. 开通视觉智能服务
3. 获取API Key
4. 填入 `lib/config/app_config.dart`

## 📄 License

MIT License

## 🤝 贡献

欢迎提交Issue和Pull Request！

---

**PhotoSort** - 让相册整理更智能 ✨