import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

class DeviceInfoPage extends StatefulWidget {
  final String title;
  const DeviceInfoPage({super.key, required this.title});

  @override
  State<DeviceInfoPage> createState() => _DevState();
}

class _DevState extends State<DeviceInfoPage> {
  Map<String, String> rows = {};

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final d = DeviceInfoPlugin();
    final out = <String, String>{};
    final pkg = await PackageInfo.fromPlatform();
    out['应用'] = pkg.appName + ' ' + pkg.version + '+' + pkg.buildNumber;
    out['包名'] = pkg.packageName;
    if (Platform.isIOS) {
      final i = await d.iosInfo;
      out['设备'] = i.utsname.machine;
      out['型号'] = i.model;
      out['名称'] = i.name;
      out['系统'] = i.systemName + ' ' + i.systemVersion;
      out['是否真机'] = i.isPhysicalDevice ? '是' : '否';
      out['标识符'] = i.identifierForVendor ?? '-';
    } else {
      out['平台'] = Platform.operatingSystem + ' ' + Platform.operatingSystemVersion;
    }
    out['CPU 核数'] = Platform.numberOfProcessors.toString();
    setState(() => rows = out);
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: '真实读取设备信息',
      body: SectionCard(
        child: Column(
          children: rows.entries
              .map((e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 90, child: Text(e.key, style: const TextStyle(fontSize: 12.5, color: AppTheme.textDim))),
                        Expanded(child: Text(e.value, style: const TextStyle(fontSize: 12.5))),
                      ],
                    ),
                  ))
              .toList(),
        ),
      ),
    );
  }
}

/// 明确说明能力边界的页面（iOS 没有对应系统能力）
class UnsupportedPage extends StatelessWidget {
  final String title;
  final String reason;
  final String? alternative;
  const UnsupportedPage({super.key, required this.title, required this.reason, this.alternative});

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: title,
      body: Column(
        children: [
          SectionCard(
            title: '这个功能在 iOS 上怎么处理',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(reason, style: const TextStyle(fontSize: 13, height: 1.7)),
                if (alternative != null) ...[
                  const SizedBox(height: 10),
                  Text('替代方案：' + alternative!, style: const TextStyle(fontSize: 12.5, height: 1.7, color: AppTheme.textDim)),
                ],
              ],
            ),
          ),
          const SectionCard(
            child: Text(
              '原版对应的是 Android 独有能力（无障碍/悬浮窗/包管理/系统传感器等），iOS 沙盒没有等价接口。',
              style: TextStyle(fontSize: 11.5, color: AppTheme.textDim, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

/// LED / 看板：滚动字幕
class MarqueePage extends StatefulWidget {
  final String title;
  const MarqueePage({super.key, required this.title});

  @override
  State<MarqueePage> createState() => _MqState();
}

class _MqState extends State<MarqueePage> with SingleTickerProviderStateMixin {
  final ctrl = TextEditingController(text: '小喵工具大师');
  late final AnimationController anim = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  double size = 48;
  Color color = Colors.amber;

  @override
  void dispose() {
    anim.dispose();
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      body: Column(
        children: [
          SectionCard(
            child: TextField(controller: ctrl, onChanged: (_) => setState(() {})),
          ),
          SectionCard(
            child: Row(
              children: [
                Expanded(child: Slider(value: size, min: 20, max: 120, onChanged: (v) => setState(() => size = v))),
                IconButton(
                  onPressed: () => setState(() => color = color == Colors.amber ? Colors.cyanAccent : Colors.amber),
                  icon: Icon(Icons.palette, color: color),
                ),
              ],
            ),
          ),
          Container(
            height: 120,
            margin: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(14)),
            clipBehavior: Clip.hardEdge,
            child: AnimatedBuilder(
              animation: anim,
              builder: (ctx, _) {
                final w = MediaQuery.of(ctx).size.width;
                final x = w - (w + 900) * anim.value;
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Transform.translate(
                    offset: Offset(x, 0),
                    child: Text(
                      ctrl.text,
                      style: TextStyle(fontSize: size, color: color, fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 本地清单（记账 / 待办 / 习惯 / 收藏 / 打卡）：shared_preferences 持久化
class StoreListPage extends StatefulWidget {
  final String title;
  final String storageKey;
  final String hint;
  const StoreListPage({super.key, required this.title, required this.storageKey, this.hint = '新增一条'});

  @override
  State<StoreListPage> createState() => _StoreState();
}

class _StoreState extends State<StoreListPage> {
  final items = <String>[];
  final ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final raw = p.getString(widget.storageKey);
      if (raw != null) {
        final list = (jsonDecode(raw) as List).map((e) => e.toString()).toList();
        setState(() => items
          ..clear()
          ..addAll(list));
      }
    });
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(widget.storageKey, jsonEncode(items));
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: '本地保存，不上传',
      body: Column(
        children: [
          SectionCard(
            child: Row(
              children: [
                Expanded(child: TextField(controller: ctrl, decoration: InputDecoration(hintText: widget.hint))),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    if (ctrl.text.trim().isEmpty) return;
                    setState(() {
                      items.insert(0, ctrl.text.trim());
                      ctrl.clear();
                    });
                    save();
                  },
                  child: const Text('添加'),
                ),
              ],
            ),
          ),
          ...items.asMap().entries.map((e) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    Expanded(child: Text(e.value, style: const TextStyle(fontSize: 13))),
                    IconButton(
                      onPressed: () {
                        setState(() => items.removeAt(e.key));
                        save();
                      },
                      icon: const Icon(Icons.delete_outline, size: 18, color: AppTheme.textDim),
                    ),
                  ],
                ),
              )),
          if (items.isEmpty)
            const SectionCard(child: Text('还没有记录。', style: TextStyle(fontSize: 12, color: AppTheme.textDim))),
        ],
      ),
    );
  }
}

/// 简易画板
class CanvasPage extends StatefulWidget {
  final String title;
  const CanvasPage({super.key, required this.title});

  @override
  State<CanvasPage> createState() => _CanvasState();
}

class _CanvasState extends State<CanvasPage> {
  final strokes = <List<Offset>>[];
  Color color = Colors.amberAccent;
  double width = 4;

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      body: Column(
        children: [
          SectionCard(
            child: Row(
              children: [
                Expanded(
                  child: Slider(value: width, min: 1, max: 20, onChanged: (v) => setState(() => width = v)),
                ),
                Wrap(
                  spacing: 8,
                  children: [Colors.amberAccent, Colors.cyanAccent, Colors.white, Colors.pinkAccent]
                      .map((c) => GestureDetector(
                            onTap: () => setState(() => color = c),
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: Border.all(color: color == c ? Colors.white : Colors.transparent, width: 2),
                              ),
                            ),
                          ))
                      .toList(),
                ),
                IconButton(onPressed: () => setState(() => strokes.clear()), icon: const Icon(Icons.clear)),
              ],
            ),
          ),
          Container(
            height: 480,
            decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(14)),
            clipBehavior: Clip.hardEdge,
            child: GestureDetector(
              onPanStart: (d) => setState(() => strokes.add([d.localPosition])),
              onPanUpdate: (d) => setState(() => strokes.last.add(d.localPosition)),
              child: CustomPaint(painter: _Painter(strokes, color, width), size: Size.infinite),
            ),
          ),
        ],
      ),
    );
  }
}

class _Painter extends CustomPainter {
  final List<List<Offset>> strokes;
  final Color color;
  final double width;
  _Painter(this.strokes, this.color, this.width);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      for (var i = 0; i < s.length - 1; i++) {
        canvas.drawLine(s[i], s[i + 1], p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Painter old) => true;
}
