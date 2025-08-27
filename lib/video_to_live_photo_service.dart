import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:video_thumbnail/video_thumbnail.dart';
import 'dart:math';

/// Live照片转换结果
class LivePhotoResult {
  final bool success;
  final String? imagePath;
  final String? videoPath;
  final String? error;

  LivePhotoResult({
    required this.success,
    this.imagePath,
    this.videoPath,
    this.error,
  });
}

/// 视频转Live照片服务
class VideoToLivePhotoService {

  /// 将视频转换为Live照片格式
  Future<LivePhotoResult> convertVideoToLivePhoto(File videoFile) async {
    try {
      // 1. 生成唯一的标识符用于关联图片和视频
      final String assetId = _generateAssetId();

      // 2. 获取应用文档目录
      final Directory appDir = await getApplicationDocumentsDirectory();
      final String livePhotoDir = path.join(appDir.path, 'LivePhotos');
      await Directory(livePhotoDir).create(recursive: true);

      // 3. 生成文件名
      final String baseName = path.basenameWithoutExtension(videoFile.path);
      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String fileName = '${baseName}_$timestamp';

      // 4. 从视频中提取关键帧作为静态图片
      final String? thumbnailPath = await _extractKeyFrame(
          videoFile,
          path.join(livePhotoDir, '$fileName.jpg')
      );

      if (thumbnailPath == null) {
        return LivePhotoResult(
          success: false,
          error: '无法从视频中提取关键帧',
        );
      }

      // 5. 处理视频文件（复制并添加元数据）
      final String videoPath = path.join(livePhotoDir, '$fileName.MOV');
      await _processVideoFile(videoFile, videoPath, assetId);

      // 6. 处理图片文件（转换为HEIC并添加元数据）
      final String imagePath = path.join(livePhotoDir, '$fileName.HEIC');
      await _processImageFile(thumbnailPath, imagePath, assetId);

      // 7. 创建.pvt目录结构（iOS Live照片格式）
      await _createLivePhotoStructure(imagePath, videoPath, fileName, livePhotoDir);

      return LivePhotoResult(
        success: true,
        imagePath: imagePath,
        videoPath: videoPath,
      );

    } catch (e) {
      return LivePhotoResult(
        success: false,
        error: e.toString(),
      );
    }
  }

  /// 生成资源标识符
  String _generateAssetId() {
    final random = Random();
    final bytes = List<int>.generate(16, (i) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
  }

  /// 从视频中提取关键帧
  Future<String?> _extractKeyFrame(File videoFile, String outputPath) async {
    try {
      final uint8list = await VideoThumbnail.thumbnailData(
        video: videoFile.path,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 1080, // 设置最大宽度
        quality: 90,    // 设置图片质量
        timeMs: 0,      // 提取第一帧
      );

      if (uint8list != null) {
        final File outputFile = File(outputPath);
        await outputFile.writeAsBytes(uint8list);
        return outputPath;
      }

      return null;
    } catch (e) {
      print('提取关键帧失败: $e');
      return null;
    }
  }

  /// 处理视频文件
  Future<void> _processVideoFile(File sourceVideo, String outputPath, String assetId) async {
    // 复制视频文件
    await sourceVideo.copy(outputPath);

    // 这里应该添加视频元数据，包含assetId
    // 由于Flutter限制，这部分需要通过平台特定代码实现
    // 或者使用FFmpeg等工具
    await _addVideoMetadata(outputPath, assetId);
  }

  /// 处理图片文件
  Future<void> _processImageFile(String sourcePath, String outputPath, String assetId) async {
    // 复制图片文件（这里简化处理，实际应该转换为HEIC格式）
    final File sourceFile = File(sourcePath);
    await sourceFile.copy(outputPath);

    // 添加图片元数据
    await _addImageMetadata(outputPath, assetId);
  }

  /// 添加视频元数据
  Future<void> _addVideoMetadata(String videoPath, String assetId) async {
    // 这里需要添加QuickTime元数据
    // 实际实现需要使用平台特定代码或FFmpeg
    // 元数据键: com.apple.quicktime.content.identifier
    // 值: assetId

    // 临时实现：创建一个包含元数据信息的文件
    final File metadataFile = File('${videoPath}.metadata');
    await metadataFile.writeAsString('asset_id:$assetId');
  }

  /// 添加图片元数据
  Future<void> _addImageMetadata(String imagePath, String assetId) async {
    // 这里需要添加EXIF元数据
    // 实际实现需要使用图片处理库
    // 元数据键: MakerNote.AssetIdentifier (值为"17")
    // 值: assetId

    // 临时实现：创建一个包含元数据信息的文件
    final File metadataFile = File('${imagePath}.metadata');
    await metadataFile.writeAsString('asset_id:$assetId');
  }

  /// 创建Live照片目录结构
  Future<void> _createLivePhotoStructure(
      String imagePath,
      String videoPath,
      String fileName,
      String baseDir
      ) async {
    // 创建.pvt目录（Live照片容器）
    final String pvtDir = path.join(baseDir, '$fileName.pvt');
    await Directory(pvtDir).create(recursive: true);

    // 复制文件到.pvt目录中
    final String pvtImagePath = path.join(pvtDir, '$fileName.HEIC');
    final String pvtVideoPath = path.join(pvtDir, '$fileName.MOV');

    await File(imagePath).copy(pvtImagePath);
    await File(videoPath).copy(pvtVideoPath);

    // 创建元数据文件
    final File metadataFile = File(path.join(pvtDir, 'metadata'));
    await metadataFile.writeAsString('''
{
  "version": "1.0",
  "type": "live_photo",
  "image": "$fileName.HEIC",
  "video": "$fileName.MOV",
  "created": "${DateTime.now().toIso8601String()}"
}
''');
  }
}