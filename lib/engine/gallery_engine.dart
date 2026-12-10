import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

/// 图集/壁纸引擎：真实抓取多个图源，支持分页、详情、保存。
class GalleryToolPage extends StatefulWidget {
  final String title;
  final String keyword;
  final String source; // duitang | huaban | bing | baidu
  const GalleryToolPage({super.key, required this.title, this.keyword = '壁纸', this.source = 'duitang'});

  @override
  State<GalleryToolPage> createState() => _GalState();
}

class _GalState extends State<GalleryToolPage> {
  final dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 15),
    headers: {
      'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 Mobile/15E148',
    },
  ));
  final ctrl = TextEditingController();
  late String kw = widget.keyword;
  late String src = widget.source;
  int page = 1;
  bool busy = false;
  String err = '';
  final List<String> imgs = [];

  @override
  void initState() {
    super.initState();
    ctrl.text = kw;
    load(reset: true);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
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
      final q = Uri.encodeComponent(kw);
      if (src == 'duitang') {
        final r = await dio.get('http://www.duitang.com/napi/blog/list/by_search/?include_fields=album&kw=' +
            q + '&start=' + ((page - 1) * 24).toString() + '&limit=24');
        final list = (r.data['data']?['object_list'] as List?) ?? const [];
        for (final e in list) {
          final covers = e['album']?['covers'] as List?;
          if (covers != null && covers.isNotEmpty) imgs.add(covers.first.toString());
        }
      } else if (src == 'huaban') {
        final r = await dio.get('http://api.huaban.com/search?q=' + q + '&per_page=30&page=' + page.toString());
        final list = (r.data['pins'] as List?) ?? const [];
        for (final e in list) {
          final f = e['file'];
          if (f != null && f['key'] != null) imgs.add('https://hbimg.huabanimg.com/' + f['key'].toString());
        }
      } else if (src == 'bing') {
        final r = await dio.get('https://www.bing.com/HPImageArchive.aspx?format=js&idx=' +
            ((page - 1) * 8).toString() + '&n=8&mkt=zh-CN');
        final list = (r.data['images'] as List?) ?? const [];
        for (final e in list) {
          imgs.add('https://www.bing.com' + e['url'].toString());
        }
      } else {
        final r = await dio.get('https://image.baidu.com/search/acjson?tn=resultjson_com&word=' +
            q + '&pn=' + ((page - 1) * 20).toString() + '&rn=20');
        final list = (r.data['data'] as List?) ?? const [];
        for (final e in list) {
          final url = e['middleURL'] ?? e['thumbURL'];
          if (url != null) imgs.add(url.toString());
        }
      }
      page++;
      if (imgs.isEmpty) err = '这个源没返回图片，换个源或关键词试试';
    } catch (e) {
      err = '请求失败: ' + e.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save(String url) async {
    try {
      final r = await dio.get<List<int>>(url, options: Options(responseType: ResponseType.bytes));
      final d = await getApplicationDocumentsDirectory();
      final dir = Directory(d.path + '/xiaomiao_out');
      if (!await dir.exists()) await dir.create(recursive: true);
      final p = dir.path + '/img_' + DateTime.now().millisecondsSinceEpoch.toString() + '.jpg';
      await File(p).writeAsBytes(r.data ?? []);
      toast(context, '已保存: ' + p);
    } catch (e) {
      toast(context, '保存失败: ' + e.toString());
    }
  }

  void openDetail(String url) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          actions: [
            IconButton(
              icon: const Icon(Icons.download),
              onPressed: () => save(url),
            ),
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: () => Share.share(url),
            ),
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
      subtitle: '图源: ' + src + '   关键词: ' + kw,
      body: Column(
        children: [
          SectionCard(
            child: Column(
              children: [
                TextField(
                  controller: ctrl,
                  decoration: const InputDecoration(hintText: '关键词'),
                  onSubmitted: (v) {
                    kw = v;
                    load(reset: true);
                  },
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['duitang', 'huaban', 'bing', 'baidu']
                      .map((e) => ChoiceChip(
                            label: Text(e),
                            selected: src == e,
                            onSelected: (_) {
                              setState(() => src = e);
                              load(reset: true);
                            },
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          if (err.isNotEmpty)
            SectionCard(child: Text(err, style: const TextStyle(fontSize: 12, color: Colors.redAccent))),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 0.72,
            ),
            itemCount: imgs.length,
            itemBuilder: (ctx, i) => GestureDetector(
              onTap: () => openDetail(imgs[i]),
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
                  errorWidget: (_, __, ___) =>
                      Container(color: AppTheme.cardAlt, child: const Icon(Icons.broken_image_outlined, size: 18)),
                ),
              ),
            ),
          ),
          if (busy) const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
          if (!busy && imgs.isNotEmpty)
            SectionCard(
              child: OutlinedButton(onPressed: () => load(), child: const Text('加载更多')),
            ),
        ],
      ),
    );
  }
}
