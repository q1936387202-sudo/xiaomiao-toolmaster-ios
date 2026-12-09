import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/endpoints.dart';
import '../data/http.dart';

class ResourceSearchPage extends StatefulWidget {
  const ResourceSearchPage({super.key});
  @override
  State<ResourceSearchPage> createState() => _ResState();
}

class _ResState extends State<ResourceSearchPage> {
  final ctrl = TextEditingController();
  bool busy = false;
  String err = '';
  List<Map<String, dynamic>> items = [];

  Future<void> search() async {
    if (ctrl.text.trim().isEmpty) return;
    setState(() {
      busy = true;
      err = '';
      items = [];
    });
    try {
      final url = Ep.zhuyunso + Uri.encodeComponent(ctrl.text.trim());
      final data = await Http.getJson(url);
      final list = (data is Map && data['data'] is List) ? data['data'] as List : const [];
      setState(() {
        items = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      });
    } catch (e) {
      setState(() => err = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '资源搜索',
      subtitle: '蓝奏云资源聚合（原版 ZhuyunsoSearchV2 同源接口）',
      body: Column(
        children: [
          SectionCard(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: ctrl,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => search(),
                    decoration: const InputDecoration(hintText: '关键词，如 电影 / 软件 / 小说'),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: busy ? null : search, child: const Text('搜索')),
              ],
            ),
          ),
          if (busy) const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
          if (err.isNotEmpty) SectionCard(child: Text('请求失败: ' + err, style: const TextStyle(color: Colors.redAccent, fontSize: 12))),
          ...items.map((e) {
            final title = (e['title'] ?? '').toString();
            final link = (e['link'] ?? '').toString();
            final size = (e['size'] ?? '').toString();
            final date = (e['dates'] ?? '').toString();
            return SectionCard(
              child: InkWell(
                onTap: () async {
                  final uri = Uri.tryParse(link);
                  if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
                onLongPress: () {
                  Clipboard.setData(ClipboardData(text: link));
                  toast(context, '链接已复制');
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(date, style: const TextStyle(fontSize: 11, color: AppTheme.textDim)),
                        const SizedBox(width: 10),
                        Text(size, style: const TextStyle(fontSize: 11, color: AppTheme.textDim)),
                        const Spacer(),
                        const Icon(Icons.open_in_new, size: 14, color: AppTheme.textDim),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
          if (!busy && items.isEmpty && err.isEmpty)
            const SectionCard(
              child: Text(
                '提示：长按结果可复制链接。原版的「网盘聚合搜索」由服务端下发的 JS 脚本（disk_search.js）驱动，脚本已随包放在 assets/js/disk_search.js，可后续用 JS 引擎接回。',
                style: TextStyle(fontSize: 12, color: AppTheme.textDim, height: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}

class GalleryPage extends StatefulWidget {
  const GalleryPage({super.key});
  @override
  State<GalleryPage> createState() => _GalState();
}

class _GalState extends State<GalleryPage> {
  final ctrl = TextEditingController(text: '少女');
  String src = '堆糖';
  bool busy = false;
  String err = '';
  List<String> imgs = [];

  Future<void> load() async {
    setState(() {
      busy = true;
      err = '';
      imgs = [];
    });
    try {
      final kw = Uri.encodeComponent(ctrl.text.trim());
      if (src == '堆糖') {
        final data = await Http.getJson(Ep.duitangSearch + kw + '&start=0&limit=30');
        final list = (data['data']?['object_list'] as List?) ?? const [];
        for (final e in list) {
          final covers = e['album']?['covers'] as List?;
          if (covers != null && covers.isNotEmpty) imgs.add(covers.first.toString());
        }
      } else if (src == '花瓣') {
        final data = await Http.getJson(Ep.huabanSearch + kw + '&per_page=30&page=1');
        final list = (data['pins'] as List?) ?? const [];
        for (final e in list) {
          final f = e['file'];
          if (f != null && f['key'] != null) imgs.add('https://hbimg.huabanimg.com/' + f['key'].toString());
        }
      } else {
        final data = await Http.getJson('https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=8&mkt=zh-CN');
        final list = (data['images'] as List?) ?? const [];
        for (final e in list) {
          imgs.add('https://www.bing.com' + e['url'].toString());
        }
      }
      setState(() {});
    } catch (e) {
      setState(() => err = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '图集 / 壁纸',
      subtitle: '堆糖 · 花瓣 · 必应 三源',
      body: Column(
        children: [
          SectionCard(
            child: Column(
              children: [
                TextField(
                  controller: ctrl,
                  decoration: const InputDecoration(hintText: '关键词（必应源忽略）'),
                  onSubmitted: (_) => load(),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['堆糖', '花瓣', '必应']
                      .map((e) => ChoiceChip(
                            label: Text(e),
                            selected: src == e,
                            onSelected: (_) {
                              setState(() => src = e);
                              load();
                            },
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          if (busy) const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()),
          if (err.isNotEmpty) SectionCard(child: Text(err, style: const TextStyle(fontSize: 12, color: Colors.redAccent))),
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
              onTap: () => Navigator.of(ctx).push(MaterialPageRoute(
                builder: (_) => Scaffold(
                  backgroundColor: Colors.black,
                  appBar: AppBar(backgroundColor: Colors.black),
                  body: Center(child: InteractiveViewer(child: CachedNetworkImage(imageUrl: imgs[i]))),
                ),
              )),
              onLongPress: () {
                Clipboard.setData(ClipboardData(text: imgs[i]));
                toast(context, '图片直链已复制');
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: CachedNetworkImage(
                  imageUrl: imgs[i],
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: AppTheme.cardAlt),
                  errorWidget: (_, __, ___) => Container(color: AppTheme.cardAlt, child: const Icon(Icons.broken_image_outlined)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MagnetPage extends StatefulWidget {
  const MagnetPage({super.key});
  @override
  State<MagnetPage> createState() => _MagState();
}

class _MagState extends State<MagnetPage> {
  final ctrl = TextEditingController();
  String out = '';
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '磁力工具',
      subtitle: '解析 magnet / 校验接口（原版 magnet2List、verify/magnetic）',
      body: Column(
        children: [
          SectionCard(
            title: '磁力链接',
            child: TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'magnet:?xt=urn:btih:...'),
            ),
          ),
          SectionCard(
            child: Column(
              children: [
                PrimaryButton(
                  label: '解析文件列表',
                  busy: busy,
                  onTap: () async {
                    setState(() {
                      busy = true;
                      out = '';
                    });
                    try {
                      final hash = RegExp(r'btih:([a-zA-Z0-9]+)').firstMatch(ctrl.text)?.group(1) ?? ctrl.text.trim();
                      final r = await Http.dio.post(
                        'http://company.1foo.com/index.php?r=xl/magnet2List&hash=' + hash,
                        data: 'hash=' + hash,
                        options: null,
                      );
                      setState(() => out = const JsonEncoder.withIndent('  ').convert(r.data));
                    } catch (e) {
                      setState(() => out = '解析失败: ' + e.toString());
                    } finally {
                      if (mounted) setState(() => busy = false);
                    }
                  },
                ),
                const SizedBox(height: 10),
                PrimaryButton(
                  label: '校验磁力有效性',
                  onTap: () async {
                    try {
                      final r = await Http.getJson(Ep.magnetVerify);
                      setState(() => out = const JsonEncoder.withIndent('  ').convert(r));
                    } catch (e) {
                      setState(() => out = e.toString());
                    }
                  },
                ),
              ],
            ),
          ),
          if (out.isNotEmpty) OutBox(text: out),
        ],
      ),
    );
  }
}

class ApiRunnerPage extends StatefulWidget {
  const ApiRunnerPage({super.key});
  @override
  State<ApiRunnerPage> createState() => _ApiState();
}

class _ApiState extends State<ApiRunnerPage> {
  final urlCtrl = TextEditingController(text: 'http://newapi.if4.ttyt.cc/json/search?keywords=test');
  final bodyCtrl = TextEditingController();
  String method = 'GET';
  String out = '';
  bool busy = false;

  Future<void> run() async {
    setState(() {
      busy = true;
      out = '';
    });
    try {
      dynamic r;
      if (method == 'GET') {
        r = await Http.getJson(urlCtrl.text.trim());
      } else {
        r = await Http.postJson(urlCtrl.text.trim(), data: bodyCtrl.text);
      }
      setState(() => out = const JsonEncoder.withIndent('  ').convert(r));
    } catch (e) {
      setState(() => out = '请求失败: ' + e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '接口调试',
      subtitle: '复刻自原版的多接口校验工具：任意 URL 直连',
      body: Column(
        children: [
          SectionCard(
            child: Column(
              children: [
                TextField(controller: urlCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'URL')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    ChoiceChip(label: const Text('GET'), selected: method == 'GET', onSelected: (_) => setState(() => method = 'GET')),
                    const SizedBox(width: 8),
                    ChoiceChip(label: const Text('POST'), selected: method == 'POST', onSelected: (_) => setState(() => method = 'POST')),
                  ],
                ),
                if (method == 'POST') ...[
                  const SizedBox(height: 10),
                  TextField(controller: bodyCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'Body')),
                ],
              ],
            ),
          ),
          SectionCard(child: PrimaryButton(label: '发送请求', busy: busy, onTap: run)),
          if (out.isNotEmpty) OutBox(text: out),
        ],
      ),
    );
  }
}
