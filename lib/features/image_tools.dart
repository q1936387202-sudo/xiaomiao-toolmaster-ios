import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

/// 输出目录：iOS 沙盒 Documents/xiaomiao_out（配合 UIFileSharingEnabled 可在“文件”App 里看到）
Future<Directory> outDir() async {
  final d = await getApplicationDocumentsDirectory();
  final out = Directory(d.path + '/xiaomiao_out');
  if (!await out.exists()) await out.create(recursive: true);
  return out;
}

Future<List<String>> pickImages() async {
  final r = await FilePicker.platform.pickFiles(
    type: FileType.image,
    allowMultiple: true,
    withData: false,
  );
  if (r == null) return [];
  return r.files.map((f) => f.path).whereType<String>().toList();
}

Future<String> saveBytes(String name, List<int> bytes) async {
  final dir = await outDir();
  final f = File(dir.path + '/' + name);
  await f.writeAsBytes(bytes);
  return f.path;
}

class PickRow extends StatelessWidget {
  final int count;
  final VoidCallback onPick;
  final VoidCallback? onClear;
  const PickRow({super.key, required this.count, required this.onPick, this.onClear});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: '素材',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPick,
                  icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                  label: Text(count == 0 ? '选择图片' : '已选 ' + count.toString() + ' 张，再选可追加'),
                ),
              ),
              if (onClear != null) ...[
                const SizedBox(width: 8),
                IconButton(onPressed: onClear, icon: const Icon(Icons.delete_outline)),
              ],
            ],
          ),
          if (count > 0)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                '输出保存在：文件App / 我的 iPhone / xiaomiao_ios / xiaomiao_out',
                style: TextStyle(fontSize: 11.5, color: AppTheme.textDim),
              ),
            ),
        ],
      ),
    );
  }
}

abstract class ImgToolPage extends StatefulWidget {
  const ImgToolPage({super.key});
}

abstract class ImgToolState<T extends ImgToolPage> extends State<T> {
  final List<String> files = [];
  bool busy = false;
  String out = '';

  Future<void> pick() async {
    final r = await pickImages();
    if (r.isEmpty) return;
    setState(() => files.addAll(r));
  }

  void clear() => setState(() {
        files.clear();
        out = '';
      });

  String stamp(String base, String suffix, String ext) {
    final dot = base.lastIndexOf('.');
    final stem = dot > 0 ? base.substring(0, dot) : base;
    final ts = DateTime.now().millisecondsSinceEpoch.toString();
    return stem + '_' + suffix + ts.substring(ts.length - 5) + '.' + ext;
  }

  Future<void> runBatch(Future<List<String>> Function(Uint8List data, String name) handler) async {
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
      for (final p in files) {
        final data = await File(p).readAsBytes();
        final base = p.split(RegExp(r'[\\/]')).last;
        final saved = await handler(data, base);
        log.addAll(saved.map((s) => '✔ ' + s));
      }
    } catch (e) {
      log.add('✘ 失败: ' + e.toString());
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          out = log.join('\n');
        });
      }
    }
  }

  Widget buildImageBody(Widget options) {
    return Column(
      children: [
        PickRow(count: files.length, onPick: pick, onClear: files.isEmpty ? null : clear),
        SectionCard(title: '参数', child: options),
        if (out.isNotEmpty) OutBox(text: out, title: '结果'),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 1. 图片压缩
// ---------------------------------------------------------------------------
class ImageCompressPage extends ImgToolPage {
  const ImageCompressPage({super.key});
  @override
  State<ImageCompressPage> createState() => _CompressState();
}

class _CompressState extends ImgToolState<ImageCompressPage> {
  double quality = 70;
  double scale = 100;

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '图片压缩',
      subtitle: '质量 + 尺寸双重压缩，输出 JPG',
      body: buildImageBody(Column(
        children: [
          Row(children: [
            const SizedBox(width: 66, child: Text('质量', style: TextStyle(fontSize: 12.5))),
            Expanded(
              child: Slider(
                value: quality,
                min: 10,
                max: 100,
                divisions: 18,
                label: quality.round().toString(),
                onChanged: (v) => setState(() => quality = v),
              ),
            ),
            Text(quality.round().toString(), style: const TextStyle(fontSize: 12.5)),
          ]),
          Row(children: [
            const SizedBox(width: 66, child: Text('缩放', style: TextStyle(fontSize: 12.5))),
            Expanded(
              child: Slider(
                value: scale,
                min: 10,
                max: 100,
                divisions: 18,
                label: scale.round().toString() + '%',
                onChanged: (v) => setState(() => scale = v),
              ),
            ),
            Text(scale.round().toString() + '%', style: const TextStyle(fontSize: 12.5)),
          ]),
          const SizedBox(height: 12),
          PrimaryButton(
            label: '开始压缩',
            icon: Icons.compress,
            busy: busy,
            onTap: () => runBatch((data, name) async {
              var im = img.decodeImage(data);
              if (im == null) return [name + ' 不是有效图片'];
              if (scale < 100) {
                im = img.copyResize(
                  im,
                  width: (im.width * scale / 100).round(),
                  height: (im.height * scale / 100).round(),
                );
              }
              final bytes = img.encodeJpg(im, quality: quality.round());
              final path = await saveBytes(stamp(name, 'cmp', 'jpg'), bytes);
              return [path];
            }),
          ),
        ],
      )),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. 格式转换
// ---------------------------------------------------------------------------
class ImageConvertPage extends ImgToolPage {
  const ImageConvertPage({super.key});
  @override
  State<ImageConvertPage> createState() => _ConvertState();
}

class _ConvertState extends ImgToolState<ImageConvertPage> {
  String target = 'jpg';

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '图片格式转换',
      subtitle: 'JPG / PNG / BMP / TGA 互转',
      body: buildImageBody(Column(
        children: [
          Wrap(
            spacing: 8,
            children: ['jpg', 'png', 'bmp', 'tga']
                .map((e) => ChoiceChip(
                      label: Text(e.toUpperCase()),
                      selected: target == e,
                      onSelected: (_) => setState(() => target = e),
                    ))
                .toList(),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: '开始转换',
            icon: Icons.swap_horiz,
            busy: busy,
            onTap: () => runBatch((data, name) async {
              final im = img.decodeImage(data);
              if (im == null) return [name + ' 不是有效图片'];
              List<int> bytes;
              switch (target) {
                case 'png':
                  bytes = img.encodePng(im);
                  break;
                case 'bmp':
                  bytes = img.encodeBmp(im);
                  break;
                case 'tga':
                  bytes = img.encodeTga(im);
                  break;
                default:
                  bytes = img.encodeJpg(im, quality: 92);
              }
              final path = await saveBytes(stamp(name, 'conv', target), bytes);
              return [path];
            }),
          ),
        ],
      )),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. 缩放裁剪
// ---------------------------------------------------------------------------
class ImageResizePage extends ImgToolPage {
  const ImageResizePage({super.key});
  @override
  State<ImageResizePage> createState() => _ResizeState();
}

class _ResizeState extends ImgToolState<ImageResizePage> {
  final wCtrl = TextEditingController(text: '1080');
  final hCtrl = TextEditingController(text: '1080');
  String mode = '拉伸';

  @override
  void dispose() {
    wCtrl.dispose();
    hCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '缩放 / 裁剪',
      subtitle: '按像素尺寸拉伸、居中裁剪或等比填充',
      body: buildImageBody(Column(
        children: [
          Row(
            children: [
              Expanded(child: TextField(controller: wCtrl, decoration: const InputDecoration(labelText: '宽 px'))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: hCtrl, decoration: const InputDecoration(labelText: '高 px'))),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: ['拉伸', '居中裁剪', '等比填充']
                .map((e) => ChoiceChip(
                      label: Text(e),
                      selected: mode == e,
                      onSelected: (_) => setState(() => mode = e),
                    ))
                .toList(),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: '开始处理',
            icon: Icons.crop,
            busy: busy,
            onTap: () => runBatch((data, name) async {
              final im = img.decodeImage(data);
              if (im == null) return [name + ' 不是有效图片'];
              final tw = int.tryParse(wCtrl.text) ?? im.width;
              final th = int.tryParse(hCtrl.text) ?? im.height;
              late img.Image res;
              if (mode == '拉伸') {
                res = img.copyResize(im, width: tw, height: th);
              } else if (mode == '居中裁剪') {
                final ratio = tw / th;
                var cw = im.width;
                var ch = (im.width / ratio).round();
                if (ch > im.height) {
                  ch = im.height;
                  cw = (im.height * ratio).round();
                }
                final cropped = img.copyCrop(
                  im,
                  x: ((im.width - cw) / 2).round(),
                  y: ((im.height - ch) / 2).round(),
                  width: cw,
                  height: ch,
                );
                res = img.copyResize(cropped, width: tw, height: th);
              } else {
                final canvas = img.Image(width: tw, height: th);
                img.fill(canvas, color: img.ColorRgb8(0, 0, 0));
                final scaled = img.copyResize(
                  im,
                  width: tw,
                  height: (im.height * tw / im.width).round(),
                );
                img.compositeImage(canvas, scaled, dstY: ((th - scaled.height) / 2).round());
                res = canvas;
              }
              final path = await saveBytes(stamp(name, 'size', 'jpg'), img.encodeJpg(res, quality: 92));
              return [path];
            }),
          ),
        ],
      )),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. 旋转翻转
// ---------------------------------------------------------------------------
class ImageRotatePage extends ImgToolPage {
  const ImageRotatePage({super.key});
  @override
  State<ImageRotatePage> createState() => _RotateState();
}

class _RotateState extends ImgToolState<ImageRotatePage> {
  String op = '右转90度';

  img.Image apply(img.Image im) {
    switch (op) {
      case '左转90度':
        return img.copyRotate(im, angle: -90);
      case '旋转180度':
        return img.copyRotate(im, angle: 180);
      case '水平翻转':
        return img.flipHorizontal(im);
      case '垂直翻转':
        return img.flipVertical(im);
      default:
        return img.copyRotate(im, angle: 90);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '旋转 / 翻转',
      body: buildImageBody(Column(
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['右转90度', '左转90度', '旋转180度', '水平翻转', '垂直翻转']
                .map((e) => ChoiceChip(
                      label: Text(e),
                      selected: op == e,
                      onSelected: (_) => setState(() => op = e),
                    ))
                .toList(),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: '执行',
            icon: Icons.rotate_right,
            busy: busy,
            onTap: () => runBatch((data, name) async {
              final im = img.decodeImage(data);
              if (im == null) return [name + ' 不是有效图片'];
              final path = await saveBytes(stamp(name, 'rot', 'jpg'), img.encodeJpg(apply(im), quality: 92));
              return [path];
            }),
          ),
        ],
      )),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. 滤镜 / 色彩
// ---------------------------------------------------------------------------
class ImageFilterPage extends ImgToolPage {
  const ImageFilterPage({super.key});
  @override
  State<ImageFilterPage> createState() => _FilterState();
}

class _FilterState extends ImgToolState<ImageFilterPage> {
  double brightness = 0;
  double contrast = 0;
  double saturation = 0;
  double blur = 0;
  bool grey = false;

  @override
  Widget build(BuildContext context) {
    Widget slider(String label, double v, double min, double max, ValueChanged<double> onChanged) {
      return Row(children: [
        SizedBox(width: 62, child: Text(label, style: const TextStyle(fontSize: 12.5))),
        Expanded(child: Slider(value: v, min: min, max: max, onChanged: (x) => setState(() => onChanged(x)))),
        SizedBox(width: 38, child: Text(v.toStringAsFixed(0), style: const TextStyle(fontSize: 12))),
      ]);
    }

    return ToolScaffold(
      title: '滤镜 / 色彩调整',
      body: buildImageBody(Column(
        children: [
          slider('亮度', brightness, -100, 100, (v) => brightness = v),
          slider('对比度', contrast, -100, 100, (v) => contrast = v),
          slider('饱和度', saturation, -100, 100, (v) => saturation = v),
          slider('模糊', blur, 0, 20, (v) => blur = v),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('灰度', style: TextStyle(fontSize: 13)),
            value: grey,
            onChanged: (v) => setState(() => grey = v),
          ),
          const SizedBox(height: 6),
          PrimaryButton(
            label: '应用滤镜',
            icon: Icons.auto_fix_high,
            busy: busy,
            onTap: () => runBatch((data, name) async {
              var im = img.decodeImage(data);
              if (im == null) return [name + ' 不是有效图片'];
              if (brightness != 0 || contrast != 0 || saturation != 0) {
                im = img.adjustColor(
                  im,
                  brightness: brightness == 0 ? null : 1 + brightness / 100,
                  contrast: contrast == 0 ? null : 1 + contrast / 100,
                  saturation: saturation == 0 ? null : 1 + saturation / 100,
                );
              }
              if (blur > 0) im = img.gaussianBlur(im, radius: blur.round());
              if (grey) im = img.grayscale(im);
              final path = await saveBytes(stamp(name, 'flt', 'jpg'), img.encodeJpg(im, quality: 92));
              return [path];
            }),
          ),
        ],
      )),
    );
  }
}

// ---------------------------------------------------------------------------
// 6. 文字水印
// ---------------------------------------------------------------------------
class ImageWatermarkPage extends ImgToolPage {
  const ImageWatermarkPage({super.key});
  @override
  State<ImageWatermarkPage> createState() => _WatermarkState();
}

class _WatermarkState extends ImgToolState<ImageWatermarkPage> {
  final ctrl = TextEditingController(text: '小喵工具大师');
  String pos = '右下';

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '图片加水印',
      body: buildImageBody(Column(
        children: [
          TextField(controller: ctrl, decoration: const InputDecoration(labelText: '水印文字')),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: ['左上', '右上', '居中', '左下', '右下']
                .map((e) => ChoiceChip(
                      label: Text(e),
                      selected: pos == e,
                      onSelected: (_) => setState(() => pos = e),
                    ))
                .toList(),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: '添加水印',
            icon: Icons.branding_watermark,
            busy: busy,
            onTap: () => runBatch((data, name) async {
              final im = img.decodeImage(data);
              if (im == null) return [name + ' 不是有效图片'];
              final font = im.width > 900 ? img.arial48 : img.arial24;
              final text = ctrl.text.isEmpty ? 'watermark' : ctrl.text;
              final margin = (im.width * 0.03).round().clamp(8, 64);
              final tw = text.length * (font.size ~/ 2);
              var x = margin;
              var y = margin;
              if (pos.contains('右')) x = im.width - tw - margin;
              if (pos.contains('下')) y = im.height - font.size - margin;
              if (pos == '居中') {
                x = ((im.width - tw) / 2).round();
                y = ((im.height - font.size) / 2).round();
              }
              img.drawString(
                im,
                text,
                font: font,
                x: x < 0 ? 0 : x,
                y: y < 0 ? 0 : y,
                color: img.ColorRgba8(255, 255, 255, 200),
              );
              final path = await saveBytes(stamp(name, 'wm', 'jpg'), img.encodeJpg(im, quality: 92));
              return [path];
            }),
          ),
        ],
      )),
    );
  }
}

// ---------------------------------------------------------------------------
// 7. 九宫格切图
// ---------------------------------------------------------------------------
class ImageGridPage extends ImgToolPage {
  const ImageGridPage({super.key});
  @override
  State<ImageGridPage> createState() => _GridState();
}

class _GridState extends ImgToolState<ImageGridPage> {
  int n = 3;

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '九宫格切图',
      subtitle: '切成 N×N 张，用于朋友圈 / 小红书',
      body: buildImageBody(Column(
        children: [
          Wrap(
            spacing: 8,
            children: [2, 3, 4]
                .map((e) => ChoiceChip(
                      label: Text(e.toString() + ' x ' + e.toString()),
                      selected: n == e,
                      onSelected: (_) => setState(() => n = e),
                    ))
                .toList(),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: '开始切割',
            icon: Icons.grid_view,
            busy: busy,
            onTap: () => runBatch((data, name) async {
              final im = img.decodeImage(data);
              if (im == null) return [name + ' 不是有效图片'];
              final cw = im.width ~/ n;
              final ch = im.height ~/ n;
              final res = <String>[];
              for (var y = 0; y < n; y++) {
                for (var x = 0; x < n; x++) {
                  final part = img.copyCrop(im, x: x * cw, y: y * ch, width: cw, height: ch);
                  res.add(await saveBytes(
                    stamp(name, 'g' + (y + 1).toString() + (x + 1).toString(), 'jpg'),
                    img.encodeJpg(part, quality: 92),
                  ));
                }
              }
              return res;
            }),
          ),
        ],
      )),
    );
  }
}

// ---------------------------------------------------------------------------
// 8. 长图拼接
// ---------------------------------------------------------------------------
class ImageStitchPage extends ImgToolPage {
  const ImageStitchPage({super.key});
  @override
  State<ImageStitchPage> createState() => _StitchState();
}

class _StitchState extends ImgToolState<ImageStitchPage> {
  bool vertical = true;

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '长图拼接',
      subtitle: '多张图片纵向或横向合并为一张',
      body: buildImageBody(Column(
        children: [
          Wrap(
            spacing: 8,
            children: [true, false]
                .map((e) => ChoiceChip(
                      label: Text(e ? '纵向拼接' : '横向拼接'),
                      selected: vertical == e,
                      onSelected: (_) => setState(() => vertical = e),
                    ))
                .toList(),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: '开始拼接',
            icon: Icons.merge_type,
            busy: busy,
            onTap: () async {
              if (files.length < 2) {
                toast(context, '至少选 2 张');
                return;
              }
              setState(() => busy = true);
              try {
                final ims = <img.Image>[];
                for (final p in files) {
                  final im = img.decodeImage(await File(p).readAsBytes());
                  if (im != null) ims.add(im);
                }
                if (ims.isEmpty) throw '没有可用图片';
                late img.Image canvas;
                if (vertical) {
                  final w = ims.map((e) => e.width).reduce((a, b) => a < b ? a : b);
                  final scaled = ims.map((e) => img.copyResize(e, width: w)).toList();
                  final h = scaled.fold<int>(0, (a, e) => a + e.height);
                  canvas = img.Image(width: w, height: h);
                  var y = 0;
                  for (final e in scaled) {
                    img.compositeImage(canvas, e, dstY: y);
                    y += e.height;
                  }
                } else {
                  final h = ims.map((e) => e.height).reduce((a, b) => a < b ? a : b);
                  final scaled = ims.map((e) => img.copyResize(e, height: h)).toList();
                  final w = scaled.fold<int>(0, (a, e) => a + e.width);
                  canvas = img.Image(width: w, height: h);
                  var x = 0;
                  for (final e in scaled) {
                    img.compositeImage(canvas, e, dstX: x);
                    x += e.width;
                  }
                }
                final path = await saveBytes(
                  'stitch_' + DateTime.now().millisecondsSinceEpoch.toString() + '.jpg',
                  img.encodeJpg(canvas, quality: 92),
                );
                setState(() => out = '✔ ' + path);
              } catch (e) {
                setState(() => out = '✘ ' + e.toString());
              } finally {
                if (mounted) setState(() => busy = false);
              }
            },
          ),
        ],
      )),
    );
  }
}

// ---------------------------------------------------------------------------
// 9. 图片取色
// ---------------------------------------------------------------------------
class ImageColorPickPage extends ImgToolPage {
  const ImageColorPickPage({super.key});
  @override
  State<ImageColorPickPage> createState() => _ColorState();
}

class _ColorState extends ImgToolState<ImageColorPickPage> {
  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '图片取色',
      subtitle: '按 5×5 网格采样，输出 HEX / RGB',
      body: buildImageBody(Column(
        children: [
          PrimaryButton(
            label: '开始取色',
            icon: Icons.palette_outlined,
            busy: busy,
            onTap: () async {
              if (files.isEmpty) {
                toast(context, '先选图片');
                return;
              }
              setState(() => busy = true);
              try {
                final im = img.decodeImage(await File(files.first).readAsBytes());
                if (im == null) throw '不是有效图片';
                final res = <String>[];
                for (var y = 1; y <= 5; y++) {
                  for (var x = 1; x <= 5; x++) {
                    final px = im.getPixel((im.width * x / 6).round(), (im.height * y / 6).round());
                    String hex(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();
                    final code = '#' + hex(px.r.toInt()) + hex(px.g.toInt()) + hex(px.b.toInt());
                    res.add('(' + x.toString() + ',' + y.toString() + ') ' + code +
                        '  rgb(' + px.r.toInt().toString() + ',' + px.g.toInt().toString() + ',' + px.b.toInt().toString() + ')');
                  }
                }
                setState(() => out = res.join('\n'));
              } catch (e) {
                setState(() => out = '✘ ' + e.toString());
              } finally {
                if (mounted) setState(() => busy = false);
              }
            },
          ),
        ],
      )),
    );
  }
}
