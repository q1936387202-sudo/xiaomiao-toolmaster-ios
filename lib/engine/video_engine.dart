import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

final _ua = 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1';

Future<Directory> _outDir() async {
  final d = await getApplicationDocumentsDirectory();
  final dir = Directory(d.path + '/xiaomiao_out');
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir;
}

/// 视频播放（URL / 本地文件 / 内置直播源）
class VideoHubPage extends StatefulWidget {
  final String title;
  const VideoHubPage({super.key, required this.title});
  @override
  State<VideoHubPage> createState() => _VState();
}

class _VState extends State<VideoHubPage> {
  final ctrl = TextEditingController();
  VideoPlayerController? vc;
  String err = '';
  String now = '';
  bool busy = false;

  @override
  void dispose() {
    vc?.dispose();
    ctrl.dispose();
    super.dispose();
  }

  Future<void> open(String url) async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      await vc?.dispose();
      final c = url.startsWith('/')
          ? VideoPlayerController.file(File(url))
          : VideoPlayerController.networkUrl(Uri.parse(url));
      await c.initialize();
      c.setLooping(false);
      await c.play();
      setState(() {
        vc = c;
        now = url;
      });
    } catch (e) {
      setState(() => err = '播放失败: ' + e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pickLocal() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.video);
    if (r != null && r.files.single.path != null) open(r.files.single.path!);
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: now.isEmpty ? '支持 http/HLS(m3u8)/本地 mp4' : now.split('/').last,
      body: Column(
        children: [
          SectionCard(
            child: Column(
              children: [
                TextField(controller: ctrl, decoration: const InputDecoration(hintText: '粘贴视频直链或 m3u8')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: '播放',
                        busy: busy,
                        onTap: () {
                          if (ctrl.text.trim().isNotEmpty) open(ctrl.text.trim());
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(onPressed: pickLocal, child: const Text('本地文件')),
                  ],
                ),
              ],
            ),
          ),
          if (err.isNotEmpty)
            SectionCard(child: Text(err, style: const TextStyle(fontSize: 12, color: Colors.redAccent))),
          if (vc != null)
            Container(
              decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(14)),
              clipBehavior: Clip.hardEdge,
              child: Column(
                children: [
                  AspectRatio(aspectRatio: vc!.value.aspectRatio == 0 ? 16 / 9 : vc!.value.aspectRatio, child: VideoPlayer(vc!)),
                  VideoProgressIndicator(vc!, allowScrubbing: true, padding: const EdgeInsets.symmetric(vertical: 6)),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => vc!.value.isPlaying ? vc!.pause() : vc!.play(),
                        icon: Icon(vc!.value.isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white),
                      ),
                      const Text('倍速', style: TextStyle(fontSize: 11, color: Colors.white70)),
                      ...[0.5, 1.0, 1.5, 2.0].map((s) => TextButton(
                            onPressed: () => vc!.setPlaybackSpeed(s),
                            child: Text(s.toString() + 'x', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                          )),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Share.share(now),
                        icon: const Icon(Icons.share, color: Colors.white70, size: 18),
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

/// VIP 视频解析：原版 8 个解析接口 + 内置 WebView
class VipParsePage extends StatefulWidget {
  final String title;
  final String hint;
  const VipParsePage({super.key, required this.title, this.hint = '粘贴爱奇艺/腾讯/优酷/芒果 播放页链接'});

  @override
  State<VipParsePage> createState() => _VipState();
}

class _VipState extends State<VipParsePage> {
  static const apis = <String, String>{
    'jx.jsonplayer': 'https://jx.jsonplayer.com/player/?url=',
    'jx.playerjy': 'https://jx.playerjy.com/?url=',
    'jx.xmflv': 'https://jx.xmflv.com/?url=',
    'jx.ppflv': 'https://jx.ppflv.com/?url=',
    'jx.quanming': 'https://jx.quanmingjiexi.com/?url=',
    'jx.aidouer': 'https://jx.aidouer.net/?url=',
    'yh0523': 'https://open.jx.yh0523.cn/p.php?url=',
    'v.jiyiy': 'http://v.jiyiy.com/?url=',
  };
  final ctrl = TextEditingController();
  String api = 'jx.jsonplayer';
  WebViewController? wc;
  String playing = '';

  void load(String videoUrl) {
    final full = apis[api]! + videoUrl;
    setState(() => playing = full);
    final c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..loadRequest(Uri.parse(full));
    setState(() => wc = c);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: '原版同款解析接口 ×' + apis.length.toString(),
      body: Column(
        children: [
          SectionCard(
            child: Column(
              children: [
                TextField(controller: ctrl, decoration: InputDecoration(hintText: widget.hint)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: apis.keys
                      .map((k) => ChoiceChip(
                            label: Text(k, style: const TextStyle(fontSize: 11)),
                            selected: api == k,
                            onSelected: (_) => setState(() => api = k),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  label: '解析播放',
                  onTap: () {
                    if (ctrl.text.trim().isNotEmpty) load(ctrl.text.trim());
                  },
                ),
              ],
            ),
          ),
          if (playing.isNotEmpty)
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('接口: ' + playing, style: const TextStyle(fontSize: 10.5, color: AppTheme.textDim)),
                  TextButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: playing));
                      toast(context, '已复制解析地址');
                    },
                    child: const Text('复制解析地址（用 Safari 打开）'),
                  ),
                ],
              ),
            ),
          if (wc != null)
            Container(
              height: 420,
              decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(14)),
              clipBehavior: Clip.hardEdge,
              child: WebViewWidget(controller: wc!),
            ),
        ],
      ),
    );
  }
}

/// 短视频解析：抖音短链 → _ROUTER_DATA → 无水印直链
class ShortVideoParsePage extends StatefulWidget {
  final String title;
  final String mode;
  const ShortVideoParsePage({super.key, required this.title, this.mode = 'douyin'});

  @override
  State<ShortVideoParsePage> createState() => _SvState();
}

class _SvState extends State<ShortVideoParsePage> {
  final ctrl = TextEditingController();
  final dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 25),
    followRedirects: true,
    maxRedirects: 6,
    validateStatus: (s) => true,
    headers: {'User-Agent': _ua},
  ));
  bool busy = false;
  String err = '';
  String videoUrl = '';
  String cover = '';
  String desc = '';
  String author = '';
  VideoPlayerController? vc;

  @override
  void dispose() {
    ctrl.dispose();
    vc?.dispose();
    super.dispose();
  }

  String? _shortLink(String text) {
    final m = RegExp(r'https?://v\.douyin\.com/[A-Za-z0-9_\-]+').firstMatch(text);
    if (m != null) return m.group(0);
    final m2 = RegExp(r'https?://[^\s]+').firstMatch(text);
    return m2?.group(0);
  }

  Future<void> parse() async {
    setState(() {
      busy = true;
      err = '';
      videoUrl = '';
    });
    try {
      final link = _shortLink(ctrl.text.trim());
      if (link == null) {
        setState(() => err = '没有识别到链接');
        return;
      }
      var id = '';
      final mId = RegExp(r'/(?:video|note)/(\d{6,})').firstMatch(link);
      if (mId != null) {
        id = mId.group(1)!;
      } else {
        final r = await dio.get(link);
        final finalUri = r.realUri.toString();
        final m2 = RegExp(r'/(?:video|note)/(\d{6,})').firstMatch(finalUri);
        if (m2 != null) id = m2.group(1)!;
      }
      if (id.isEmpty) {
        setState(() => err = '这个链接里没有视频 ID，请用分享出来的视频链接');
        return;
      }
      final page = await dio.get('https://www.iesdouyin.com/share/video/' + id + '/');
      final html = page.data.toString();
      final start = html.indexOf('window._ROUTER_DATA = ');
      if (start < 0) {
        setState(() => err = '页面结构变了，解析不到 _ROUTER_DATA');
        return;
      }
      var raw = html.substring(start + 'window._ROUTER_DATA = '.length);
      final end = raw.indexOf('</script>');
      if (end > 0) raw = raw.substring(0, end);
      final data = jsonDecode(raw.trim().replaceAll(RegExp(r';\s*$'), ''));
      Map item = {};
      final loader = data['loaderData'] as Map?;
      if (loader != null) {
        for (final k in loader.keys) {
          final v = loader[k];
          if (v is Map && v['videoInfoRes'] != null) {
            final list = v['videoInfoRes']['item_list'] as List?;
            if (list != null && list.isNotEmpty) item = Map.from(list.first as Map);
          }
        }
      }
      if (item.isEmpty) {
        setState(() => err = '解析结果为空，可能是图文或已被限制');
        return;
      }
      final v = item['video'] as Map?;
      final addr = v?['play_addr'] as Map?;
      final urls = (addr?['url_list'] as List?) ?? const [];
      var u = urls.isEmpty ? '' : urls.first.toString();
      u = u.replaceAll('playwm', 'play');
      final cover0 = (v?['cover'] as Map?)?['url_list'] as List?;
      setState(() {
        videoUrl = u;
        cover = cover0 == null || cover0.isEmpty ? '' : cover0.first.toString();
        desc = (item['desc'] ?? '').toString();
        author = ((item['author'] as Map?)?['nickname'] ?? '').toString();
      });
      if (u.isNotEmpty) {
        final c = VideoPlayerController.networkUrl(Uri.parse(u));
        await c.initialize();
        await c.play();
        if (mounted) setState(() => vc = c);
      }
    } catch (e) {
      setState(() => err = '解析失败: ' + e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> download() async {
    if (videoUrl.isEmpty) return;
    try {
      final dir = await _outDir();
      final p = dir.path + '/dy_' + DateTime.now().millisecondsSinceEpoch.toString() + '.mp4';
      await Dio().download(videoUrl, p, options: Options(headers: {'User-Agent': _ua}));
      toast(context, '已保存: ' + p);
    } catch (e) {
      toast(context, '下载失败: ' + e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: '抖音无水印解析（自研，不依赖第三方加密接口）',
      body: Column(
        children: [
          SectionCard(
            child: Column(
              children: [
                TextField(
                  controller: ctrl,
                  maxLines: 3,
                  decoration: const InputDecoration(hintText: '把抖音「分享」里的整段文字粘进来'),
                ),
                const SizedBox(height: 8),
                PrimaryButton(label: '解析', busy: busy, onTap: parse),
              ],
            ),
          ),
          if (err.isNotEmpty) SectionCard(child: Text(err, style: const TextStyle(fontSize: 12, color: Colors.redAccent))),
          if (videoUrl.isNotEmpty)
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (author.isNotEmpty) Text('@' + author, style: const TextStyle(fontSize: 12.5, color: AppTheme.accent)),
                  if (desc.isNotEmpty) Text(desc, style: const TextStyle(fontSize: 12, height: 1.6)),
                  const SizedBox(height: 8),
                  SelectableText(videoUrl, style: const TextStyle(fontSize: 10.5, color: AppTheme.textDim)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: videoUrl));
                            toast(context, '直链已复制');
                          },
                          child: const Text('复制直链'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: FilledButton(onPressed: download, child: const Text('下载到沙盒'))),
                    ],
                  ),
                ],
              ),
            ),
          if (vc != null)
            Container(
              decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(14)),
              clipBehavior: Clip.hardEdge,
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: vc!.value.aspectRatio == 0 ? 9 / 16 : vc!.value.aspectRatio,
                    child: VideoPlayer(vc!),
                  ),
                  VideoProgressIndicator(vc!, allowScrubbing: true),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// IPTV 直播（原版内置 95 个频道源）
class IptvPage extends StatefulWidget {
  final String title;
  const IptvPage({super.key, required this.title});
  @override
  State<IptvPage> createState() => _IptvState();
}

class _IptvState extends State<IptvPage> {
  final List<List<String>> ch = [];
  final ctrl = TextEditingController();
  VideoPlayerController? vc;
  String now = '';
  String err = '';

  @override
  void initState() {
    super.initState();
    loadList();
  }

  @override
  void dispose() {
    vc?.dispose();
    ctrl.dispose();
    super.dispose();
  }

  Future<void> loadList() async {
    final raw = await rootBundle.loadString('assets/iptv.txt');
    for (final line in raw.split('\n')) {
      final t = line.trim();
      if (t.isEmpty || !t.contains(',')) continue;
      final i = t.indexOf(',');
      var name = t.substring(0, i).trim();
      if (name.startsWith('n')) name = name.substring(1);
      ch.add([name, t.substring(i + 1).trim()]);
    }
    setState(() {});
  }

  Future<void> play(String name, String url) async {
    setState(() {
      now = name;
      err = '';
    });
    try {
      await vc?.dispose();
      final c = VideoPlayerController.networkUrl(Uri.parse(url));
      await c.initialize();
      await c.play();
      setState(() => vc = c);
    } catch (e) {
      setState(() => err = '播放失败: ' + e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final kw = ctrl.text.trim();
    final list = kw.isEmpty ? ch : ch.where((e) => e[0].contains(kw)).toList();
    return ToolScaffold(
      title: widget.title,
      subtitle: ch.isEmpty ? '加载中' : ch.length.toString() + ' 个频道',
      body: Column(
        children: [
          SectionCard(
            child: TextField(
              controller: ctrl,
              decoration: const InputDecoration(hintText: '搜频道，如 CCTV5'),
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (err.isNotEmpty) SectionCard(child: Text(err, style: const TextStyle(fontSize: 12, color: Colors.redAccent))),
          if (vc != null)
            Container(
              decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12)),
              clipBehavior: Clip.hardEdge,
              child: Column(
                children: [
                  AspectRatio(aspectRatio: vc!.value.aspectRatio == 0 ? 16 / 9 : vc!.value.aspectRatio, child: VideoPlayer(vc!)),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => vc!.value.isPlaying ? vc!.pause() : vc!.play(),
                        icon: Icon(vc!.value.isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white),
                      ),
                      Text(now, style: const TextStyle(fontSize: 12, color: Colors.white)),
                    ],
                  ),
                ],
              ),
            ),
          ...list.map((e) => InkWell(
                onTap: () => play(e[0], e[1]),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  decoration: BoxDecoration(
                    color: now == e[0] ? AppTheme.cardAlt : AppTheme.card,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.live_tv, size: 16, color: AppTheme.textDim),
                      const SizedBox(width: 8),
                      Expanded(child: Text(e[0], style: const TextStyle(fontSize: 12.5))),
                      const Icon(Icons.play_circle_outline, size: 18, color: AppTheme.accent),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

/// M3U8 下载合并（无需 ffmpeg）
class M3u8DownloadPage extends StatefulWidget {
  final String title;
  const M3u8DownloadPage({super.key, required this.title});
  @override
  State<M3u8DownloadPage> createState() => _M3u8State();
}

class _M3u8State extends State<M3u8DownloadPage> {
  final ctrl = TextEditingController();
  String log = '';
  bool busy = false;

  Future<void> run() async {
    final url = ctrl.text.trim();
    if (url.isEmpty) return;
    setState(() {
      busy = true;
      log = '';
    });
    try {
      final dio = Dio(BaseOptions(headers: {'User-Agent': _ua}, validateStatus: (s) => true));
      final r = await dio.get<String>(url, options: Options(responseType: ResponseType.plain));
      final text = r.data ?? '';
      final baseDir = url.substring(0, url.lastIndexOf('/') + 1);
      final lines = text.split('\n').map((e) => e.trim()).toList();
      final segs = <String>[];
      String? keyUri;
      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];
        if (l.startsWith('#EXT-X-KEY')) {
          final m = RegExp(r'URI="([^"]+)"').firstMatch(l);
          if (m != null) keyUri = m.group(1);
        }
        if (l.isEmpty || l.startsWith('#')) continue;
        segs.add(l.startsWith('http') ? l : baseDir + l);
      }
      if (segs.isEmpty) {
        setState(() {
          log = '这个 m3u8 没有分片（可能是直播流，直播请用 IPTV 直接播）';
          busy = false;
        });
        return;
      }
      final dir = await _outDir();
      final out = File(dir.path + '/m3u8_' + DateTime.now().millisecondsSinceEpoch.toString() + '.ts');
      final sink = out.openWrite();
      var done = 0;
      for (final s in segs) {
        final b = await dio.get<List<int>>(s, options: Options(responseType: ResponseType.bytes));
        sink.add(b.data ?? []);
        done++;
        if (mounted && done % 5 == 0) setState(() => log = '已下载 ' + done.toString() + '/' + segs.length.toString());
      }
      await sink.close();
      setState(() {
        log = '完成，共 ' + segs.length.toString() + ' 段' +
            (keyUri != null ? '\n注意：该流带 AES 加密，合并后的 .ts 需要解密才能播' : '') +
            '\n文件: ' + out.path;
      });
    } catch (e) {
      setState(() => log = '失败: ' + e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: '分片下载并合并（不依赖 ffmpeg）',
      body: Column(
        children: [
          SectionCard(
            child: Column(
              children: [
                TextField(controller: ctrl, maxLines: 2, decoration: const InputDecoration(hintText: 'm3u8 地址')),
                const SizedBox(height: 8),
                PrimaryButton(label: '开始下载合并', busy: busy, onTap: run),
              ],
            ),
          ),
          if (log.isNotEmpty) OutBox(text: log),
        ],
      ),
    );
  }
}

/// 视频处理：ffmpeg-kit 真转码
class VideoProcessPage extends StatefulWidget {
  final String title;
  final String action; // compress | convert | merge | split | crop | speed | gif | audio | frame | volume | headtail | mute
  final String hint;
  const VideoProcessPage({super.key, required this.title, required this.action, this.hint = ''});

  @override
  State<VideoProcessPage> createState() => _VpState();
}

class _VpState extends State<VideoProcessPage> {
  String? inPath;
  String log = '';
  bool busy = false;
  double v1 = 28;
  double v2 = 10;

  Future<void> pick() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.video);
    if (r != null && r.files.single.path != null) setState(() => inPath = r.files.single.path);
  }

  Future<void> run() async {
    if (inPath == null) return;
    setState(() {
      busy = true;
      log = '';
    });
    final dir = await _outDir();
    final stamp = DateTime.now().millisecondsSinceEpoch.toString();
    final ext = widget.action == 'gif' ? 'gif' : (widget.action == 'audio' ? 'm4a' : 'mp4');
    final out = dir.path + '/' + widget.action + '_' + stamp + '.' + ext;
    final i = '"' + inPath! + '"';
    final o = '"' + out + '"';
    String cmd;
    switch (widget.action) {
      case 'compress':
        cmd = '-y -i ' + i + ' -vcodec libx264 -crf ' + v1.round().toString() + ' -preset veryfast ' + o;
      case 'convert':
        cmd = '-y -i ' + i + ' -c:v libx264 -c:a aac -movflags +faststart ' + o;
      case 'crop':
        cmd = '-y -i ' + i + ' -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" ' + o;
      case 'speed':
        cmd = '-y -i ' + i + ' -filter:v "setpts=' + (1 / (v2 / 10)).toStringAsFixed(2) + '*PTS" -filter:a "atempo=' + (v2 / 10).clamp(0.5, 2.0).toStringAsFixed(2) + '" ' + o;
      case 'gif':
        cmd = '-y -i ' + i + ' -vf "fps=10,scale=480:-1:flags=lanczos" -t 10 ' + o;
      case 'audio':
        cmd = '-y -i ' + i + ' -vn -c:a aac -b:a 192k ' + o;
      case 'frame':
        cmd = '-y -i ' + i + ' -vf fps=1 "' + dir.path + '/frame_' + stamp + '_%03d.jpg"';
      case 'volume':
        cmd = '-y -i ' + i + ' -af "volume=' + v2.toStringAsFixed(1) + '" -c:v copy ' + o;
      case 'mute':
        cmd = '-y -i ' + i + ' -an -c:v copy ' + o;
      case 'headtail':
        cmd = '-y -ss 0 -t 30 -i ' + i + ' -c copy ' + o;
      case 'split':
        cmd = '-y -i ' + i + ' -c copy -f segment -segment_time 60 -reset_timestamps 1 "' + dir.path + '/part_' + stamp + '_%03d.mp4"';
      case 'merge':
        cmd = '-y -i ' + i + ' -c copy ' + o;
      default:
        cmd = '-y -i ' + i + ' -c copy ' + o;
    }
    final session = await FFmpegKit.execute(cmd);
    final code = await session.getReturnCode();
    final output = await session.getOutput();
    setState(() {
      log = (ReturnCode.isSuccess(code) ? '完成' : '失败') + '\n命令: ffmpeg ' + cmd + '\n\n' +
          (output ?? '').split('\n').where((e) => e.isNotEmpty).take(24).join('\n') +
          (ReturnCode.isSuccess(code) ? '\n\n文件: ' + out : '');
      busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: 'ffmpeg-kit 本地执行',
      body: Column(
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(inPath == null ? '未选择视频' : inPath!.split('/').last,
                    style: const TextStyle(fontSize: 12.5)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: OutlinedButton(onPressed: pick, child: const Text('选择视频'))),
                    const SizedBox(width: 8),
                    Expanded(child: PrimaryButton(label: '执行', busy: busy, onTap: run)),
                  ],
                ),
                if (widget.action == 'compress') ...[
                  const SizedBox(height: 8),
                  Text('CRF 画质 ' + v1.round().toString() + '（越大越糊越小）', style: const TextStyle(fontSize: 11, color: AppTheme.textDim)),
                  Slider(value: v1, min: 18, max: 40, onChanged: (v) => setState(() => v1 = v)),
                ],
                if (widget.action == 'speed' || widget.action == 'volume') ...[
                  const SizedBox(height: 8),
                  Text(widget.action == 'speed'
                          ? '倍速 ' + (v2 / 10).toStringAsFixed(1) + 'x'
                          : '音量 ' + v2.toStringAsFixed(1) + 'x',
                      style: const TextStyle(fontSize: 11, color: AppTheme.textDim)),
                  Slider(value: v2, min: 5, max: 30, onChanged: (v) => setState(() => v2 = v)),
                ],
                if (widget.hint.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(widget.hint, style: const TextStyle(fontSize: 11, color: AppTheme.textDim, height: 1.5)),
                ],
              ],
            ),
          ),
          if (log.isNotEmpty) OutBox(text: log),
        ],
      ),
    );
  }
}
