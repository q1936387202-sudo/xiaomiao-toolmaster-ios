import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

/// 图片类工具的通用引擎：所有原版图片工具都能在这里找到对应能力。
class GenericImagePage extends StatefulWidget {
  final String title;
  final String preset;
  const GenericImagePage({super.key, required this.title, required this.preset});

  @override
  State<GenericImagePage> createState() => _GImgState();
}

class _GImgState extends State<GenericImagePage> {
  final List<String> files = [];
  bool busy = false;
  String out = '';

  // 参数
  double quality = 80;
  double scale = 100;
  double radius = 16;
  double brightness = 0;
  double contrast = 0;
  double saturation = 0;
  double blur = 8;
  double roundR = 24;
  double wmSize = 26;
  int grid = 3;
  bool vertical = true;
  String fmt = 'jpg';
  String text = '小喵工具大师';
  String pos = '右下';
  String secret = 'xiaomiao';

  bool on(String key) => widget.preset.contains(key);

  @override
  void initState() {
    super.initState();
    if (on('灰度') || on('黑白')) saturation = -100;
    if (on('素描')) contrast = 30;
    if (on('压缩')) quality = 60;
  }

  Future<void> pick() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image, allowMultiple: true);
    if (r == null) return;
    setState(() {
      files
        ..clear()
        ..addAll(r.files.where((e) => e.path != null).map((e) => e.path!));
    });
  }

  Future<String> saveDir() async {
    final d = await getApplicationDocumentsDirectory();
    final p = Directory(d.path + '/xiaomiao_out');
    if (!await p.exists()) await p.create(recursive: true);
    return p.path;
  }

  String stampName(String src, String tag, String ext) {
    final base = src.split(RegExp(r'[/\\]')).last.split('.').first;
    final ts = DateTime.now().millisecondsSinceEpoch;
    return base + '_' + tag + '_' + ts.toString() + '.' + ext;
  }

  Future<void> run() async {
    if (files.isEmpty) {
      toast(context, '先选图片');
      return;
    }
    setState(() {
      busy = true;
      out = '';
    });
    final log = <String>[];
    try {
      final dir = await saveDir();
      for (final f in files) {
        final data = await File(f).readAsBytes();
        var im = img.decodeImage(data);
        if (im == null) {
          log.add('跳过（非图片）: ' + f);
          continue;
        }
        final tag = widget.preset.contains('压缩') ? 'cmp' : 'op';

        if (widget.preset.contains('缩放') || widget.preset.contains('裁剪')) {
          im = img.copyResize(im, width: (im.width * scale / 100).round());
        }
        if (widget.preset.contains('旋转')) im = img.copyRotate(im, angle: 90);
        if (widget.preset.contains('翻转')) im = img.flipHorizontal(im);
        if (brightness != 0 || contrast != 0 || saturation != 0) {
          im = img.adjustColor(
            im,
            brightness: brightness == 0 ? null : 1 + brightness / 100,
            contrast: contrast == 0 ? null : 1 + contrast / 100,
            saturation: saturation == 0 ? null : 1 + saturation / 100,
          );
        }
        if (widget.preset.contains('模糊')) im = img.gaussianBlur(im, radius: blur.round());
        if (widget.preset.contains('素描')) {
          final g = img.grayscale(im);
          im = img.sobel(g, amount: 1);
        }
        if (widget.preset.contains('清晰') || widget.preset.contains('增强')) {
          im = img.convolution(im, filter: const [0, -1, 0, -1, 5, -1, 0, -1, 0]);
        }
        if (widget.preset.contains('圆角')) {
          final c = img.Image(width: im.width, height: im.height, numChannels: 3);
          img.fill(c, color: img.ColorRgb8(0, 0, 0));
          final r = roundR.round();
          img.compositeImage(c, im, dstX: 0, dstY: 0);
          for (var y = 0; y < im.height; y++) {
            for (var x = 0; x < im.width; x++) {
              final dx = x < r ? r - x : (x > im.width - r ? x - (im.width - r) : 0);
              final dy = y < r ? r - y : (y > im.height - r ? y - (im.height - r) : 0);
              if (dx * dx + dy * dy > r * r) c.setPixelRgb(x, y, 0, 0, 0);
            }
          }
          im = c;
        }
        if (widget.preset.contains('水印') || widget.preset.contains('文字')) {
          final font = im.width > 900 ? img.arial48 : img.arial24;
          final margin = (im.width * 0.03).round().clamp(8, 64);
          var x = margin;
          var y = im.height - font.size - margin;
          if (pos == '左上') y = margin;
          if (pos == '右上') {
            x = im.width - text.length * (font.size ~/ 2) - margin;
            y = margin;
          }
          if (pos == '右下') x = im.width - text.length * (font.size ~/ 2) - margin;
          img.drawString(im, text, font: font, x: x < 0 ? 0 : x, y: y < 0 ? 0 : y, color: img.ColorRgba8(255, 255, 255, 220));
        }

        if (widget.preset.contains('隐写')) {
          final bytes = img.encodePng(im);
          final out2 = BytesBuilder();
          out2.add(bytes);
          final payload = secret.codeUnits;
          out2.add([0, 0, 0, payload.length]);
          out2.add(payload);
          final p = dir + '/' + stampName(f, 'hide', 'png');
          await File(p).writeAsBytes(out2.toBytes());
          log.add('已写入隐写图: ' + p);
          continue;
        }

        if (widget.preset.contains('九宫格')) {
          final cw = im.width ~/ grid;
          final ch = im.height ~/ grid;
          for (var y = 0; y < grid; y++) {
            for (var x = 0; x < grid; x++) {
              final part = img.copyCrop(im, x: x * cw, y: y * ch, width: cw, height: ch);
              final p = dir + '/' + stampName(f, 'g' + (y + 1).toString() + (x + 1).toString(), 'jpg');
              await File(p).writeAsBytes(img.encodeJpg(part, quality: 92));
              log.add(p);
            }
          }
          continue;
        }

        final ext = widget.preset.contains('转换') ? fmt : 'jpg';
        final List<int> enc;
        switch (ext) {
          case 'png':
            enc = img.encodePng(im);
            break;
          case 'bmp':
            enc = img.encodeBmp(im);
            break;
          case 'tga':
            enc = img.encodeTga(im);
            break;
          default:
            enc = img.encodeJpg(im, quality: quality.round());
        }
        final p = dir + '/' + stampName(f, tag, ext);
        await File(p).writeAsBytes(enc);
        log.add(p);
      }
      setState(() => out = '完成 ' + log.length.toString() + ' 项\n\n' + log.join('\n'));
    } catch (e) {
      setState(() => out = '出错: ' + e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: widget.preset,
      body: Column(
        children: [
          SectionCard(
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: pick,
                    icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                    label: Text(files.isEmpty ? '选择图片' : ('已选 ' + files.length.toString() + ' 张')),
                  ),
                ),
              ],
            ),
          ),
          SectionCard(
            child: Column(
              children: [
                if (widget.preset.contains('压缩'))
                  _slider('质量', quality, 10, 100, (v) => quality = v),
                if (widget.preset.contains('压缩') || widget.preset.contains('缩放'))
                  _slider('缩放%', scale, 10, 100, (v) => scale = v),
                if (widget.preset.contains('模糊')) _slider('模糊半径', blur, 1, 30, (v) => blur = v),
                if (widget.preset.contains('圆角')) _slider('圆角', roundR, 2, 80, (v) => roundR = v),
                if (widget.preset.contains('调色') || widget.preset.contains('滤镜') || widget.preset.contains('色彩')) ...[
                  _slider('亮度', brightness, -100, 100, (v) => brightness = v),
                  _slider('对比度', contrast, -100, 100, (v) => contrast = v),
                  _slider('饱和度', saturation, -100, 100, (v) => saturation = v),
                ],
                if (widget.preset.contains('水印') || widget.preset.contains('文字')) ...[
                  TextField(decoration: const InputDecoration(labelText: '文字'), onChanged: (v) => text = v),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ['左上', '右上', '右下']
                        .map((e) => ChoiceChip(label: Text(e), selected: pos == e, onSelected: (_) => setState(() => pos = e)))
                        .toList(),
                  ),
                ],
                if (widget.preset.contains('隐写'))
                  TextField(decoration: const InputDecoration(labelText: '要隐藏的文字'), onChanged: (v) => secret = v),
                if (widget.preset.contains('九宫格'))
                  Wrap(
                    spacing: 8,
                    children: [2, 3, 4]
                        .map((e) => ChoiceChip(
                              label: Text(e.toString() + 'x' + e.toString()),
                              selected: grid == e,
                              onSelected: (_) => setState(() => grid = e),
                            ))
                        .toList(),
                  ),
                if (widget.preset.contains('转换'))
                  Wrap(
                    spacing: 8,
                    children: ['jpg', 'png', 'bmp', 'tga']
                        .map((e) => ChoiceChip(
                              label: Text(e.toUpperCase()),
                              selected: fmt == e,
                              onSelected: (_) => setState(() => fmt = e),
                            ))
                        .toList(),
                  ),
                const SizedBox(height: 8),
                PrimaryButton(label: '开始处理', busy: busy, onTap: run),
              ],
            ),
          ),
          if (out.isNotEmpty) OutBox(text: out),
        ],
      ),
    );
  }

  Widget _slider(String label, double v, double min, double max, ValueChanged<double> onChanged) {
    return Row(
      children: [
        SizedBox(width: 66, child: Text(label, style: const TextStyle(fontSize: 12.5))),
        Expanded(
          child: Slider(
            value: v,
            min: min,
            max: max,
            onChanged: (x) => setState(() => onChanged(x)),
          ),
        ),
        SizedBox(width: 42, child: Text(v.toStringAsFixed(0), style: const TextStyle(fontSize: 12, color: AppTheme.textDim))),
      ],
    );
  }
}
