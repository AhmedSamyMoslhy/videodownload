import 'dart:io';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() => runApp(const MaterialApp(home: DownloadScreen()));

class DownloadScreen extends StatefulWidget {
  const DownloadScreen({super.key});
  @override
  State<DownloadScreen> createState() => _DownloadScreenState();
}

class _DownloadScreenState extends State<DownloadScreen> {
  final controller = TextEditingController();
  String message = '';
  double? progress;
  bool busy = false;

  Future<void> download() async {
    final url = controller.text.trim();
    if (url.isEmpty) {
      setState(() => message = 'اكتب الرابط الأول');
      return;
    }
    setState(() {
      busy = true;
      progress = null;
      message = 'جاري التجهيز...';
    });
    final yt = YoutubeExplode();
    File? file;
    try {
      final video = await yt.videos.get(url);
      final manifest = await yt.videos.streamsClient.getManifest(video.id);
      final info = manifest.muxed.withHighestBitrate();
      final dir = await getTemporaryDirectory();
      file = File('${dir.path}/${video.id}.${info.container.name}');
      final sink = file.openWrite();
      var received = 0;
      try {
        await for (final chunk in yt.videos.streamsClient.get(info)) {
          sink.add(chunk);
          received += chunk.length;
          if (!mounted) return;
          setState(() {
            progress = received / info.size.totalBytes;
            message = 'جاري التنزيل ${(progress! * 100).toStringAsFixed(0)}%';
          });
        }
      } finally {
        await sink.close();
      }
      await Gal.putVideo(file.path);
      message = 'تم الحفظ في المعرض';
    } catch (e) {
      message = 'حصل خطأ: $e';
    } finally {
      yt.close();
      if (file != null && await file.exists()) await file.delete();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تنزيل الفيديو')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'رابط الفيديو'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: busy ? null : download,
              child: const Text('تنزيل'),
            ),
            const SizedBox(height: 12),
            if (busy) LinearProgressIndicator(value: progress),
            const SizedBox(height: 12),
            Text(message, textDirection: TextDirection.rtl),
          ],
        ),
      ),
    );
  }
}
