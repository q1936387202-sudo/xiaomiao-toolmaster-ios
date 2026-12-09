import 'package:flutter/material.dart';

import '../features/image_tools.dart';
import '../features/life_tools.dart';
import '../features/media_tools.dart';
import '../features/net_tools.dart';
import '../features/settings_page.dart';
import '../features/text_tools.dart';

class ToolEntry {
  final String label;
  final String category;
  final IconData icon;
  final WidgetBuilder? page;
  const ToolEntry(this.label, this.category, this.icon, [this.page]);
  bool get ready => page != null;
}

const _img = Icons.image_outlined;
const _net = Icons.travel_explore;
const _txt = Icons.text_fields;
const _life = Icons.calculate_outlined;
const _media = Icons.play_circle_outline;

final List<ToolEntry> kTools = [
  // 图片
  ToolEntry('图片压缩', '图片', Icons.compress, (_) => const ImageCompressPage()),
  ToolEntry('格式转换', '图片', Icons.swap_horiz, (_) => const ImageConvertPage()),
  ToolEntry('缩放裁剪', '图片', Icons.crop, (_) => const ImageResizePage()),
  ToolEntry('旋转翻转', '图片', Icons.rotate_right, (_) => const ImageRotatePage()),
  ToolEntry('滤镜调色', '图片', Icons.auto_fix_high, (_) => const ImageFilterPage()),
  ToolEntry('图片水印', '图片', Icons.branding_watermark, (_) => const ImageWatermarkPage()),
  ToolEntry('九宫格切图', '图片', Icons.grid_view, (_) => const ImageGridPage()),
  ToolEntry('长图拼接', '图片', Icons.merge_type, (_) => const ImageStitchPage()),
  ToolEntry('图片取色', '图片', Icons.palette_outlined, (_) => const ImageColorPickPage()),

  // 资源
  ToolEntry('资源搜索', '资源', _net, (_) => const ResourceSearchPage()),
  ToolEntry('磁力工具', '资源', Icons.link, (_) => const MagnetPage()),
  ToolEntry('图集壁纸', '资源', Icons.wallpaper, (_) => const GalleryPage()),
  ToolEntry('接口调试', '资源', Icons.terminal, (_) => const ApiRunnerPage()),

  // 文本
  ToolEntry('Base64', '文本', Icons.code, (_) => const Base64Page()),
  ToolEntry('摩斯电码', '文本', Icons.graphic_eq, (_) => const MorsePage()),
  ToolEntry('RC4 加解密', '文本', Icons.lock_outline, (_) => const Rc4Page()),
  ToolEntry('哈希计算', '文本', Icons.fingerprint, (_) => const HashPage()),
  ToolEntry('文本替换', '文本', _txt, (_) => const TextReplacePage()),
  ToolEntry('随机密码', '文本', Icons.password, (_) => const PasswordPage()),

  // 生活
  ToolEntry('BMI 计算', '生活', Icons.monitor_weight_outlined, (_) => const BmiPage()),
  ToolEntry('工作日计算', '生活', Icons.event_available, (_) => const WorkdayPage()),
  ToolEntry('单位换算', '生活', Icons.straighten, (_) => const UnitPage()),
  ToolEntry('秒表', '生活', Icons.timer_outlined, (_) => const StopwatchPage()),
  ToolEntry('倒计时', '生活', Icons.hourglass_bottom, (_) => const CountdownPage()),
  ToolEntry('随机数', '生活', Icons.casino_outlined, (_) => const RandomPage()),

  // 影音
  ToolEntry('视频播放', '影音', _media, (_) => const VideoPlayerPage()),
  ToolEntry('音乐播放', '影音', Icons.music_note, (_) => const MusicPlayerPage()),

  // 其他
  ToolEntry('设置', '其他', Icons.settings, (_) => const SettingsPage()),
  ToolEntry('原生工具清单', '其他', Icons.apps, (_) => const OriginalToolsPage()),
];

final Map<String, IconData> _catIcon = {
  '图片': _img,
  '资源': _net,
  '文本': _txt,
  '生活': _life,
  '影音': _media,
  '其他': Icons.widgets_outlined,
};

IconData iconForCategory(String c) => _catIcon[c] ?? Icons.widgets_outlined;
