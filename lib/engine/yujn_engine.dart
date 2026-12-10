import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

final _dio = Dio(BaseOptions(
  connectTimeout: const Duration(seconds: 12),
  receiveTimeout: const Duration(seconds: 20),
  headers: {'User-Agent': 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36'},
));

/// 原版同源图集（api.yujn.cn / adesk），四种返回结构统一处理
class YujnGalleryPage extends StatefulWidget {
  /// cat | images | urllist | single | adesk
  final String mode;
  final String title;
  final String endpoint;
  final Map<String, String> query;
  const YujnGalleryPage({
    super.key,
    required this.title,
    required this.mode,
    required this.endpoint,
    this.query = const {},
  });

  @override
  State<YujnGalleryPage> createState() => _YState();
}

class _YState extends State<YujnGalleryPage> {
  final List<String> imgs = [];
  final List<String> tags = [];
  bool busy = false;
  String err = '';
  int page = 1;
  String cap = '';
  String cat = '36';

  static const cats = {
    '36': '美女模特',
    '6': '爱情美图',
    '30': '风景大片',
    '9': '小清新',
    '15': '动漫卡通',
    '26': '明星风尚',
    '11': '萌宠动物',
    '14': '游戏壁纸',
    '5': '汽车天下',
    '12': '炫酷时尚',
    '10': '月历壁纸',
    '29': '影视剧照',
    '22': '劲爆体育',
  };

  @override
  void initState() {
    super.initState();
    load(reset: true);
  }

  void _collect(dynamic node, List<String> out) {
    if (node is String) {
      if (node.startsWith('http') &&
          (node.contains('.jpg') || node.contains('.jpeg') || node.contains('.png') || node.contains('.webp'))) {
        out.add(node);
      }
      return;
    }
    if (node is List) {
      for (final e in node) {
        _collect(e, out);
      }
      return;
    }
    if (node is Map) {
      for (final e in node.entries) {
        _collect(e.value, out);
      }
    }
  }

  Future<void> load({bool reset = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      err = '';
      if (reset) {
        imgs.clear();
        page = 1;
      }
    });
    try {
      final q = Map<String, String>.from(widget.query);
      if (widget.mode == 'cat') {
        q['type'] = 'json';
        q['id'] = cat;
        if (page > 1) q['page'] = page.toString();
      }
      final r = await _dio.get(widget.endpoint, queryParameters: q.isEmpty ? null : q);
      final data = r.data;
      final got = <String>[];
      if (data is String) {
        _collect(data, got);
      } else {
        _collect(data, got);
      }
      // 去重
      for (final g in got) {
        if (!imgs.contains(g)) imgs.add(g);
      }
      if (data is Map) {
        final t = data['tag'] ?? data['tltle'] ?? data['title'];
        if (t != null) cap = t.toString();
      }
      page++;
      if (got.isEmpty) err = '接口没返回图片，点「换一批」重试';
    } catch (e) {
      err = '请求失败: ' + e.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save(String url) async {
    try {
      final r = await _dio.get<List<int>>(url, options: Options(responseType: ResponseType.bytes));
      final d = await getApplicationDocumentsDirectory();
      final dir = Directory(d.path + '/xiaomiao_out');
      if (!await dir.exists()) await dir.create(recursive: true);
      final p = dir.path + '/pic_' + DateTime.now().millisecondsSinceEpoch.toString() + '.jpg';
      await File(p).writeAsBytes(r.data ?? []);
      toast(context, '已保存: ' + p);
    } catch (e) {
      toast(context, '保存失败: ' + e.toString());
    }
  }

  void detail(String url) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(widget.title, style: const TextStyle(fontSize: 14)),
          actions: [
            IconButton(icon: const Icon(Icons.download), onPressed: () => save(url)),
            IconButton(icon: const Icon(Icons.share), onPressed: () => Share.share(url)),
          ],
        ),
        body: Center(child: InteractiveViewer(child: CachedNetworkImage(imageUrl: url))),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: cap.isEmpty ? '原版同源接口' : cap,
      body: Column(
        children: [
          if (widget.mode == 'cat')
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: cats.entries
                    .map((e) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(e.value, style: const TextStyle(fontSize: 11.5)),
                            selected: cat == e.key,
                            onSelected: (_) {
                              setState(() => cat = e.key);
                              load(reset: true);
                            },
                          ),
                        ))
                    .toList(),
              ),
            ),
          if (err.isNotEmpty) SectionCard(child: Text(err, style: const TextStyle(fontSize: 12, color: Colors.redAccent))),
          if (busy) const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 0.7,
            ),
            itemCount: imgs.length,
            itemBuilder: (ctx, i) => GestureDetector(
              onTap: () => detail(imgs[i]),
              onLongPress: () {
                Clipboard.setData(ClipboardData(text: imgs[i]));
                toast(context, '直链已复制');
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: CachedNetworkImage(
                  imageUrl: imgs[i],
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: AppTheme.cardAlt),
                  errorWidget: (_, __, ___) => Container(
                    color: AppTheme.cardAlt,
                    child: const Icon(Icons.broken_image_outlined, size: 18),
                  ),
                ),
              ),
            ),
          ),
          if (imgs.isNotEmpty)
            SectionCard(
              child: Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => load(), child: const Text('加载更多'))),
                  const SizedBox(width: 8),
                  Expanded(child: FilledButton(onPressed: () => load(reset: true), child: const Text('换一批'))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 纯文本返回的接口（火车票 / 公众号解析 / 歌词…）
class TextFeedPage extends StatefulWidget {
  final String title;
  final String endpoint;
  final String hint;
  final bool needQuery;
  final Map<String, String> extra;
  const TextFeedPage({
    super.key,
    required this.title,
    required this.endpoint,
    this.hint = '',
    this.needQuery = false,
    this.extra = const {},
  });

  @override
  State<TextFeedPage> createState() => _TState();
}

class _TState extends State<TextFeedPage> {
  final ctrl = TextEditingController();
  String out = '';
  bool busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    if (!widget.needQuery) run();
  }

  Future<void> run() async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final url = widget.needQuery ? widget.endpoint.replaceAll('{q}', Uri.encodeComponent(ctrl.text.trim())) : widget.endpoint;
      final r = await _dio.get(url);
      final d = r.data;
      setState(() => out = d is String ? d : const JsonEncoder.withIndent('  ').convert(d));
    } catch (e) {
      setState(() => err = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: '原版同源接口',
      body: Column(
        children: [
          if (widget.needQuery)
            SectionCard(
              child: Row(
                children: [
                  Expanded(child: TextField(controller: ctrl, decoration: InputDecoration(hintText: widget.hint))),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: busy ? null : run, child: const Text('查询')),
                ],
              ),
            )
          else
            SectionCard(child: OutlinedButton(onPressed: busy ? null : run, child: const Text('刷新'))),
          if (err.isNotEmpty) SectionCard(child: Text(err, style: const TextStyle(fontSize: 12, color: Colors.redAccent))),
          if (busy) const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()),
          if (out.isNotEmpty)
            SectionCard(
              child: SelectableText(out, style: const TextStyle(fontSize: 12.5, height: 1.6)),
            ),
        ],
      ),
    );
  }
}

/// 原版音乐库（listen.53at.com/audio/audio.json）
class AudioLibPage extends StatefulWidget {
  final String title;
  const AudioLibPage({super.key, required this.title});
  @override
  State<AudioLibPage> createState() => _AState();
}

class _AState extends State<AudioLibPage> {
  final List<List<String>> items = [];
  final player = AudioPlayer();
  bool busy = false;
  String err = '';
  String playing = '';
  int playingIndex = -1;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  void walk(dynamic node, List<String> label) {
    if (node is Map) {
      final name = node['sort_title'] ?? node['title'] ?? node['name'] ?? node['song_name'];
      final next = name == null ? label : [...label, name.toString()];
      final url = node['url'] ?? node['src'] ?? node['mp3'] ?? node['audio'];
      if (url is String && url.startsWith('http')) {
        items.add([next.isEmpty ? '音频' : next.last, url]);
      }
      for (final e in node.entries) {
        if (e.key == 'url' || e.key == 'src' || e.key == 'mp3' || e.key == 'audio') continue;
        walk(e.value, next);
      }
      return;
    }
    if (node is List) {
      for (final e in node) {
        walk(e, label);
      }
    }
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await _dio.get('http://listen.53at.com/audio/audio.json');
      items.clear();
      walk(r.data, const []);
      setState(() {});
    } catch (e) {
      setState(() => err = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> play(int i) async {
    try {
      setState(() {
        playing = items[i][0];
        playingIndex = i;
      });
      await player.setUrl(items[i][1]);
      player.play();
    } catch (e) {
      toast(context, '播放失败: ' + e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: items.isEmpty ? '原版音乐库' : items.length.toString() + ' 条音频',
      body: Column(
        children: [
          if (busy) const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
          if (err.isNotEmpty) SectionCard(child: Text(err, style: const TextStyle(fontSize: 12, color: Colors.redAccent))),
          if (playing.isNotEmpty)
            SectionCard(
              child: Row(
                children: [
                  const Icon(Icons.music_note, color: AppTheme.accent),
                  const SizedBox(width: 8),
                  Expanded(child: Text('正在播放: ' + playing, style: const TextStyle(fontSize: 12.5))),
                  IconButton(onPressed: () => player.pause(), icon: const Icon(Icons.pause)),
                  IconButton(onPressed: () => player.stop(), icon: const Icon(Icons.stop)),
                ],
              ),
            ),
          ...items.asMap().entries.take(200).map((e) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: playingIndex == e.key ? AppTheme.cardAlt : AppTheme.card,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(e.value[0], style: const TextStyle(fontSize: 12.5))),
                    IconButton(
                      onPressed: () => play(e.key),
                      icon: const Icon(Icons.play_circle_outline, size: 20, color: AppTheme.accent),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
