import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

import '../core/widgets.dart';

class VideoPlayerPage extends StatefulWidget {
  const VideoPlayerPage({super.key});
  @override
  State<VideoPlayerPage> createState() => _VidState();
}

class _VidState extends State<VideoPlayerPage> {
  final urlCtrl = TextEditingController();
  VideoPlayerController? ctrl;
  String err = '';

  Future<void> openUrl(String url) async {
    setState(() => err = '');
    final old = ctrl;
    final c = url.startsWith('http')
        ? VideoPlayerController.networkUrl(Uri.parse(url))
        : VideoPlayerController.file(File(url));
    try {
      await c.initialize();
      setState(() => ctrl = c);
      c.play();
      await old?.dispose();
    } catch (e) {
      setState(() => err = '打开失败: ' + e.toString());
    }
  }

  @override
  void dispose() {
    ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = ctrl;
    return ToolScaffold(
      title: '视频播放',
      subtitle: '支持网络地址与本地文件（iOS 走 AVPlayer）',
      body: Column(
        children: [
          SectionCard(
            child: Column(
              children: [
                TextField(controller: urlCtrl, decoration: const InputDecoration(hintText: 'm3u8 / mp4 直链')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          if (urlCtrl.text.isNotEmpty) openUrl(urlCtrl.text.trim());
                        },
                        child: const Text('播放链接'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final r = await FilePicker.platform.pickFiles(type: FileType.video);
                          final p = r?.files.single.path;
                          if (p != null) openUrl(p);
                        },
                        child: const Text('选择本地视频'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (err.isNotEmpty) SectionCard(child: Text(err, style: const TextStyle(color: Colors.redAccent, fontSize: 12))),
          if (v != null && v.value.isInitialized)
            SectionCard(
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: v.value.aspectRatio == 0 ? 16 / 9 : v.value.aspectRatio,
                    child: VideoPlayer(v),
                  ),
                  const SizedBox(height: 8),
                  VideoProgressIndicator(v, allowScrubbing: true, padding: const EdgeInsets.symmetric(vertical: 6)),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => setState(() => v.value.isPlaying ? v.pause() : v.play()),
                        icon: Icon(v.value.isPlaying ? Icons.pause : Icons.play_arrow),
                      ),
                      Text(
                        v.value.position.inMinutes.toString().padLeft(2, '0') + ':' +
                            (v.value.position.inSeconds % 60).toString().padLeft(2, '0') +
                            ' / ' +
                            v.value.duration.inMinutes.toString().padLeft(2, '0') + ':' +
                            (v.value.duration.inSeconds % 60).toString().padLeft(2, '0'),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class MusicPlayerPage extends StatefulWidget {
  const MusicPlayerPage({super.key});
  @override
  State<MusicPlayerPage> createState() => _MusicState();
}

class _MusicState extends State<MusicPlayerPage> {
  final urlCtrl = TextEditingController();
  final player = AudioPlayer();
  String msg = '';
  String cur = '';

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '音乐播放',
      subtitle: '直链播放（原版 MusicService 的网络播放能力）',
      body: Column(
        children: [
          SectionCard(
            child: Column(
              children: [
                TextField(controller: urlCtrl, decoration: const InputDecoration(hintText: '音频直链 mp3 / m4a / flac')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final url = urlCtrl.text.trim();
                          if (url.isEmpty) return;
                          try {
                            setState(() => msg = '加载中…');
                            await player.setUrl(url);
                            await player.play();
                            setState(() {
                              cur = url;
                              msg = '正在播放';
                            });
                          } catch (e) {
                            setState(() => msg = '失败: ' + e.toString());
                          }
                        },
                        child: const Text('播放'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton(onPressed: () => player.pause(), icon: const Icon(Icons.pause)),
                    IconButton(onPressed: () => player.stop(), icon: const Icon(Icons.stop)),
                  ],
                ),
              ],
            ),
          ),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cur.isEmpty ? '未加载' : cur, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5)),
                const SizedBox(height: 8),
                StreamBuilder<Duration>(
                  stream: player.positionStream,
                  builder: (ctx, snap) {
                    final pos = snap.data ?? Duration.zero;
                    final total = player.duration ?? Duration.zero;
                    return Column(
                      children: [
                        LinearProgressIndicator(
                          value: total.inMilliseconds == 0 ? 0 : pos.inMilliseconds / total.inMilliseconds,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          pos.inMinutes.toString().padLeft(2, '0') + ':' +
                              (pos.inSeconds % 60).toString().padLeft(2, '0') + ' / ' +
                              total.inMinutes.toString().padLeft(2, '0') + ':' +
                              (total.inSeconds % 60).toString().padLeft(2, '0'),
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ],
                    );
                  },
                ),
                if (msg.isNotEmpty) Text(msg, style: const TextStyle(fontSize: 11.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
