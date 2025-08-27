import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import 'dart:typed_data';
import 'video_to_live_photo_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '视频转Live照片',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const VideoToLivePhotoPage(),
    );
  }
}

class VideoToLivePhotoPage extends StatefulWidget {
  const VideoToLivePhotoPage({super.key});

  @override
  State<VideoToLivePhotoPage> createState() => _VideoToLivePhotoPageState();
}

class _VideoToLivePhotoPageState extends State<VideoToLivePhotoPage> {
  File? _selectedVideo;
  bool _isConverting = false;
  String _statusMessage = '请选择一个视频文件';
  final VideoToLivePhotoService _service = VideoToLivePhotoService();

  @override
  void initState() {
    super.initState();
    _requestPermissions();
  }

  /// 请求必要的权限
  Future<void> _requestPermissions() async {
    // 请求存储权限
    await Permission.storage.request();
    // 请求照片库权限
    await Permission.photos.request();
    // 请求媒体库权限
    await Permission.mediaLibrary.request();
  }

  /// 选择视频文件
  Future<void> _pickVideo() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.video,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedVideo = File(result.files.single.path!);
          _statusMessage = '已选择视频: ${result.files.single.name}';
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = '选择视频失败: $e';
      });
    }
  }

  /// 转换视频为Live照片
  Future<void> _convertToLivePhoto() async {
    if (_selectedVideo == null) {
      setState(() {
        _statusMessage = '请先选择一个视频文件';
      });
      return;
    }

    setState(() {
      _isConverting = true;
      _statusMessage = '正在转换中...';
    });

    try {
      // 调用转换服务
      final result = await _service.convertVideoToLivePhoto(_selectedVideo!);

      setState(() {
        _isConverting = false;
        if (result.success) {
          _statusMessage = 'Live照片创建成功！\n图片路径: ${result.imagePath}\n视频路径: ${result.videoPath}';
        } else {
          _statusMessage = '转换失败: ${result.error}';
        }
      });
    } catch (e) {
      setState(() {
        _isConverting = false;
        _statusMessage = '转换过程中发生错误: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('视频转Live照片'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 视频选择区域
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Icon(
                      Icons.video_library,
                      size: 64,
                      color: Colors.blue,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _isConverting ? null : _pickVideo,
                      child: const Text('选择视频文件'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 状态显示区域
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '状态信息:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _statusMessage,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 转换按钮
            ElevatedButton(
              onPressed: (_selectedVideo != null && !_isConverting)
                  ? _convertToLivePhoto
                  : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: _isConverting
                  ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  SizedBox(width: 8),
                  Text('转换中...'),
                ],
              )
                  : const Text(
                '转换为Live照片',
                style: TextStyle(fontSize: 16),
              ),
            ),

            const SizedBox(height: 20),

            // 说明文字
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '使用说明:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '1. 点击"选择视频文件"从相册中选择要转换的视频\n'
                          '2. 点击"转换为Live照片"开始转换过程\n'
                          '3. 转换完成后，Live照片将保存到相册中\n'
                          '4. Live照片包含静态图片和动态视频，保留原始音频',
                      style: TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}