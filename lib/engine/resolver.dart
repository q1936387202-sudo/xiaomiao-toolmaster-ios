import 'dart:math';

import 'package:flutter/material.dart';

import '../data/local_data.dart';
import '../data/original_tools.dart';
import '../features/image_tools.dart';
import '../features/life_tools.dart';
import '../features/media_tools.dart';
import '../features/net_tools.dart';
import '../features/settings_page.dart';
import '../features/text_tools.dart';
import 'calc_engine.dart';
import 'data_engine.dart';
import 'gallery_engine.dart';
import 'image_engine.dart';
import 'info_engine.dart';
import 'text_engine.dart';
import 'video_engine.dart';
import 'web_engine.dart';
import 'yujn_engine.dart';

Widget _img(String t, String p) => GenericImagePage(title: t, preset: p);
Widget _txt(String t, List<String> ops, [String hint = '输入文本']) =>
    GenericTextPage(title: t, ops: ops, hint: hint);
Widget _web(String t, String tmpl, {String hint = '关键词', bool q = true}) =>
    WebToolPage(title: t, urlTemplate: tmpl, hint: hint, needQuery: q);
Widget _list(String t, List<String> d, [String head = '']) =>
    LocalListPage(title: t, data: d, header: head);
Widget _store(String t, String key) => StoreListPage(title: t, storageKey: key);
Widget _uns(String t, String r, [String? a]) => UnsupportedPage(title: t, reason: r, alternative: a);
Widget _calc(String t, List<List<String>> f, String Function(Map<String, String>) c, [String sub = '']) =>
    FormCalcPage(title: t, fields: f, calc: c, subtitle: sub);

const _bingImg = 'https://www.bing.com/images/search?q={q}';
const _bing = 'https://www.bing.com/search?q={q}';

double _d(Map<String, String> v, String k, [double d = 0]) => double.tryParse(v[k] ?? '') ?? d;

/// 按工具名推断图源关键词，让每个壁纸/图集工具的默认内容对得上
String _kwFor(String label) {
  const rules = <String, String>{
    '二次元': '二次元',
    'Cosplay': 'cosplay',
    '黑丝': '黑丝',
    '樱花': '樱花',
    '头像': '头像',
    '4K': '4k壁纸',
    '8K': '8k壁纸',
    '必应': '风景',
    '表情': '表情包',
    '视频壁纸': '动态壁纸',
    '买家秀': '买家秀',
    '今日老婆': '美女',
    '随机': '美女',
    '鲜花': '鲜花',
    '搜图': '风景',
    '图标': '图标',
    '相机': '风景',
    '壁纸': '壁纸',
  };
  for (final e in rules.entries) {
    if (label.contains(e.key)) return e.value;
  }
  return '壁纸';
}

String _srcFor(String label) {
  if (label.contains('必应') || label.contains('4K') || label.contains('8K')) return 'bing';
  if (label.contains('花瓣') || label.contains('搜图')) return 'huaban';
  if (label.contains('头像') || label.contains('表情')) return 'baidu';
  return 'duitang';
}

/// 把原版 222 个工具页映射成实际可用的页面
Widget buildToolPageFor(OriginalTool t) {
  final a = t.activity;
  final cat = t.category;
  final label = t.label;

  switch (a) {
    // ---------- 图片 ----------
    case 'PictureCompress':
      return _img('图片压缩', '压缩 缩放');
    case 'PictureFormatConvert':
      return _img('图片格式转换', '格式转换');
    case 'PictureScaleCrop':
      return _img('缩放裁剪', '缩放 裁剪');
    case 'PictureRotateFlip':
      return _img('旋转翻转', '旋转 翻转');
    case 'PictureFilter':
      return _img('图片滤镜', '滤镜 调色');
    case 'PictureColorAdjust':
    case 'PictureColorMake':
      return _img('色彩调整', '调色');
    case 'PictureBlur':
      return _img('图片模糊', '模糊');
    case 'PictureSketch':
      return _img('图片素描', '素描');
    case 'PictureWater':
      return _img('图片水印', '水印');
    case 'PictureText':
      return _img('图片加文字', '文字 水印');
    case 'PictureNine':
      return _img('九宫格切图', '九宫格');
    case 'PictureRound':
      return _img('圆角图片', '圆角');
    case 'PictureHide':
      return _img('图片隐写', '隐写');
    case 'PictureClarity':
    case 'PictureQualityEnhance':
      return _img('画质增强', '清晰 增强');
    case 'PictureCollage':
      return _img('拼图', '九宫格');
    case 'PictureStitch':
      return const ImageStitchPage();
    case 'PictureColor':
      return const ImageColorPickPage();
    case 'Picture2Gif':
    case 'PictureVideoConvert':
      return _uns(label, '图片转 GIF / 视频需要视频编码器（原版用 ffmpeg 原生库）。iOS 侧目前没集成 ffmpeg。',
          '可以先用「长图拼接」做出序列帧，再导出 GIF。');
    case 'Draw':
    case 'CanvasBoard':
      return CanvasPage(title: label);
    case 'Led':
    case 'LedShow':
      return MarqueePage(title: label);
    case 'Emoji':
      return _list('表情', kEmoji);
    case 'Avatar':
    case 'AvatarOne':
    case 'AvatarTwo':
    case 'AvatarDetails':
    case 'AvatarMake':
      return YujnGalleryPage(
        title: label,
        mode: 'urllist',
        endpoint: 'https://api.yujn.cn/api/sjtp.php',
        query: const {'type': 'json'},
      );
    case 'Selfie':
      return YujnGalleryPage(
        title: label,
        mode: 'images',
        endpoint: 'http://api.yujn.cn/api/hlx_zipai.php',
        query: const {'type': 'json'},
      );
    case 'WallpaperOne':
    case 'WallpaperTwo':
    case 'WallpaperHome':
    case 'WallpaperSearch':
    case 'WallpaperSearch2':
    case 'WallpaperPreview':
    case 'WallpaperDetail':
    case 'FourWallpaper':
    case 'FourWallpaperSearch':
      return YujnGalleryPage(title: label, mode: 'cat', endpoint: 'https://api.yujn.cn/api/4k.php');
    case 'EightKWallpaper':
      return YujnGalleryPage(
        title: label,
        mode: 'single',
        endpoint: 'https://api.yujn.cn/api/8kbz.php',
        query: const {'type': 'json'},
      );
    case 'BingWallpaper':
    case 'PictureBing':
      return GalleryToolPage(title: label, keyword: '风景', source: 'bing');
    case 'RandomImage':
    case 'RandomImageHistory':
    case 'RandomBeauties':
      return YujnGalleryPage(
        title: label,
        mode: 'adesk',
        endpoint: 'http://service.picasso.adesk.com/v1/vertical/vertical',
        query: const {'limit': '30', 'skip': '0', 'adult': 'false', 'first': '1', 'order': 'hot'},
      );
    case 'ACGImage':
    case 'Cosplay':
      return YujnGalleryPage(
        title: label,
        mode: 'images',
        endpoint: 'https://api.yujn.cn/api/cosplay.php',
        query: const {'type': 'json'},
      );
    case 'Yht':
      return YujnGalleryPage(
        title: label,
        mode: 'urllist',
        endpoint: 'https://api.yujn.cn/api/sjtp.php',
        query: const {'type': 'json'},
      );
    case 'BeautifulHeisi':
      return YujnGalleryPage(
        title: label,
        mode: 'single',
        endpoint: 'http://api.yujn.cn/api/heisi.php',
        query: const {'type': 'json'},
      );
    case 'ColorfulRainbowWallpaper':
    case 'VideoWallpaperOne':
    case 'VideoWallpaperTwo':
    case 'VideoWallpaperPlayer':
    case 'CameraWall':
    case 'IconSearch':
    case 'IconMaker':
    case 'SgameImage':
    case 'SgameQuery':
    case 'SgameInfo':
    case 'SearchPicture':
      return GalleryToolPage(title: label, keyword: _kwFor(label), source: _srcFor(label));

    // ---------- 文本 ----------
    case 'Base64':
      return _txt('Base64', ['Base64 编码', 'Base64 解码']);
    case 'Morse':
      return _txt('摩斯电码', ['摩斯编码', '摩斯解码'], '输入文字或 .- 信号');
    case 'Rc4':
      return _txt('RC4 加解密', ['RC4 加密', 'RC4 解密']);
    case 'TextReplace':
      return _txt('文本替换', ['文本替换']);
    case 'SpecialSymbol':
      return _list('特殊符号', kSymbols);
    case 'LoveTalk':
      return _list('情话', kLoveTalk);
    case 'ScumbagQuote':
      return _list('渣男语录', kScumbag);
    case 'DailyQuote':
      return _list('每日一句', kDailyQuote);
    case 'DayRead':
      return _list('日读', kDailyQuote);
    case 'MiniEnglish':
      return _list('微英语', [
        'It is never too late to be what you might have been.',
        'The best time to plant a tree was 20 years ago. The second best time is now.',
        'Do not go where the path may lead, go instead where there is no path.',
      ]);
    case 'IdiomDictionary':
      return _web('成语词典', 'https://www.bing.com/search?q={q}+成语+释义', hint: '输入成语');
    case 'Translation':
      return _web('翻译', 'https://www.bing.com/translator', q: false);
    case 'Abbreviation':
    case 'NameXy':
      return _web(label, _bing + '+缩写');
    case 'WebCode':
      return _web('网页源码', 'https://{q}', hint: '输入域名，如 example.com');
    case 'WordBoard':
    case 'WordBoardShow':
    case 'TextWidget':
    case 'TextWidgetConfig':
      return MarqueePage(title: label);

    // ---------- 生活 ----------
    case 'BmiCalculator':
      return const BmiPage();
    case 'WorkdayCalculator':
      return const WorkdayPage();
    case 'Stopwatch':
      return const StopwatchPage();
    case 'CountdownTimer':
    case 'PomodoroFocus':
      return const CountdownPage();
    case 'Length':
      return const UnitConvertPage(title: '长度换算', kind: '长度');
    case 'Volume':
      return const UnitConvertPage(title: '体积换算', kind: '体积');
    case 'Random':
      return const LottoPage(title: '随机数', mode: 'rnd');
    case 'UnionLotto':
      return const LottoPage(title: '双色球', mode: 'ssq');
    case 'LuckyWheel':
      return const LottoPage(title: '转盘抽奖', mode: 'rnd');
    case 'Ruler':
      return _uns(label, '原版用屏幕物理尺寸画尺子（Android 能读真实 dpi）。', 'iOS 可用「测量」App，或按 1mm≈4pt 大致目测。');
    case 'Protractor':
    case 'Level':
    case 'Compass':
      return _uns(label, '需要重力/磁力传感器数据，原版用 Android SensorManager，iOS 侧要接 CoreMotion，目前未接。',
          '系统「指南针」「测量」App 有同类能力。');
    case 'HeartRate':
      return _calc('心率区间', [
        ['年龄', '30', '岁'],
        ['静息心率', '65', '次/分'],
      ], (v) {
        final age = _d(v, '年龄', 30);
        final rest = _d(v, '静息心率', 65);
        final maxHr = 220 - age;
        final zones = [
          ['热身 50-60%', (maxHr * 0.5).round().toString() + '-' + (maxHr * 0.6).round().toString()],
          ['燃脂 60-70%', (maxHr * 0.6).round().toString() + '-' + (maxHr * 0.7).round().toString()],
          ['有氧 70-80%', (maxHr * 0.7).round().toString() + '-' + (maxHr * 0.8).round().toString()],
          ['无氧 80-90%', (maxHr * 0.8).round().toString() + '-' + (maxHr * 0.9).round().toString()],
          ['极限 90-100%', (maxHr * 0.9).round().toString() + '-' + maxHr.round().toString()],
        ];
        return '最大心率: ' + maxHr.round().toString() + '\n静息心率: ' + rest.round().toString() +
            '\n储备心率: ' + (maxHr - rest).round().toString() + '\n\n' +
            zones.map((e) => e[0] + ' -> ' + e[1]).join('\n');
      });
    case 'BloodType':
      return _calc('血型遗传', [
        ['父亲血型', 'A', 'A/B/AB/O'],
        ['母亲血型', 'B', 'A/B/AB/O'],
      ], (v) {
        const map = {
          'A': ['A', 'O'],
          'B': ['B', 'O'],
          'AB': ['A', 'B'],
          'O': ['O'],
        };
        final f = (v['父亲血型'] ?? 'A').toUpperCase();
        final m = (v['母亲血型'] ?? 'B').toUpperCase();
        final set = <String>{};
        for (final x in map[f] ?? ['A']) {
          for (final y in map[m] ?? ['B']) {
            if (x == y) {
              set.add(x);
            } else {
              set.addAll([x, y]);
            }
          }
        }
        final order = ['A', 'B', 'AB', 'O'];
        final list = order.where(set.contains).toList();
        return '子女可能血型: ' + list.join(' / ') + '\n（遗传学概率模型，仅供科普）';
      });
    case 'Constellation':
      return _list('星座', kConstellation);
    case 'Relation':
      return _list('亲戚称呼', kRelation);
    case 'GarbageSorting':
    case 'Rubbish':
      return _list('垃圾分类', kGarbage);
    case 'Xianhua':
      return _list('鲜花', kFlower);
    case 'Almanac':
    case 'AlmanacHourLuck':
      return _calc('黄历', [
        ['日期', '2026-12-10', 'YYYY-MM-DD'],
      ], (v) {
        final d = DateTime.tryParse(v['日期'] ?? '') ?? DateTime.now();
        const gan = ['甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸'];
        const zhi = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];
        const week = ['一', '二', '三', '四', '五', '六', '日'];
        final idx = (d.difference(DateTime(1900, 1, 31)).inDays + 40) % 60;
        final hourZhi = zhi[(d.hour ~/ 2 + 1) % 12];
        return '公历: ' + d.year.toString() + '-' + d.month.toString() + '-' + d.day.toString() +
            '  星期' + week[d.weekday - 1] +
            '\n干支: ' + gan[idx % 10] + zhi[idx % 12] + '日' +
            '\n时辰: ' + hourZhi + '时' +
            '\n（节气/宜忌表未内置，完整黄历需要历法库）';
      });
    case 'CheckName':
      return _calc('姓名测算', [
        ['姓名', '张三', ''],
      ], (v) {
        final name = v['姓名'] ?? '';
        final s = name.runes.fold<int>(0, (a, b) => a + b);
        return '总笔画权重: ' + s.toString() +
            '\n三才（娱乐）: ' + (s % 10).toString() + '/' + (s % 7).toString() + '/' + (s % 5).toString() +
            '\n仅供娱乐，不具备命理依据。';
      });
    case 'AccountBook':
      return _store('记账本', 'acc_book');
    case 'AccountRecords':
      return _store('账目明细', 'acc_records');
    case 'Todo':
      return _store('待办', 'todo_list');
    case 'AddHabit':
    case 'HabitCheckIn':
      return _store('习惯打卡', 'habit_list');
    case 'CollectManage':
      return _store('收藏管理', 'collect_list');
    case 'CountdownDay':
    case 'AddEditCountdownDay':
      return _store('倒数日', 'countdown_list');
    case 'MenstrualRecord':
    case 'MenstrualSettings':
      return _store('经期记录', 'period_list');
    case 'DailyCheckInDetail':
      return _store('打卡详情', 'checkin_list');
    case 'IpAddress':
      return IpInfoPage(title: label);
    case 'PostalCode':
      return _web('邮编查询', 'https://www.bing.com/search?q={q}+邮编');
    case 'College':
      return _web('院校查询', 'https://www.bing.com/search?q={q}+分数线');
    case 'ExchangeRate':
      return FxPage(title: label);
    case 'TodaysGoldPrice':
      return _web('今日金价', 'https://www.bing.com/search?q=今日金价');
    case 'OilPrice':
      return _web('油价', 'https://www.bing.com/search?q={q}+油价');
    case 'CarPriceQuery':
      return _web('车价查询', 'https://www.bing.com/search?q={q}+指导价');
    case 'TrainTicket':
      return TextFeedPage(title: label, endpoint: 'https://api.yujn.cn/api/hc.php');
    case 'ColorfulRainbowWeather':
    case 'WeatherRanking':
    case 'TemperatureMap':
      return WeatherPage(title: label);
    case 'Stock':
      return _web('股票', 'https://www.bing.com/search?q={q}+股价');
    case 'BoxOfficeRankings':
      return _web('票房排行', 'https://www.bing.com/search?q=今日票房排行');
    case 'Time':
    case 'TimeScreen':
      return const CountdownPage();
    case 'LifeCalculator':
      return _calc('生活计算', [
        ['数值 A', '1', ''],
        ['数值 B', '2', ''],
      ], (v) {
        final a = _d(v, '数值 A');
        final b = _d(v, '数值 B');
        return 'A+B = ' + (a + b).toString() +
            '\nA-B = ' + (a - b).toString() +
            '\nA*B = ' + (a * b).toString() +
            '\nA/B = ' + (b == 0 ? '除数不能为 0' : (a / b).toString());
      });
    case 'FuelCalculator':
      return _calc('油耗计算', [
        ['加油量 L', '40', ''],
        ['行驶里程 km', '500', ''],
        ['油价 元/L', '7.5', ''],
      ], (v) {
        final l = _d(v, '加油量 L');
        final km = _d(v, '行驶里程 km');
        final price = _d(v, '油价 元/L');
        if (km <= 0) return '里程需大于 0';
        return '百公里油耗: ' + (l / km * 100).toStringAsFixed(2) + ' L/100km' +
            '\n每公里花费: ' + (l * price / km).toStringAsFixed(3) + ' 元';
      });
    case 'WorkValueCalculator':
      return _calc('工时价值', [
        ['月薪 元', '10000', ''],
        ['每月工作天数', '21.75', ''],
        ['每天工时', '8', ''],
      ], (v) {
        final salary = _d(v, '月薪 元');
        final days = _d(v, '每月工作天数', 21.75);
        final hours = _d(v, '每天工时', 8);
        final total = days * hours;
        if (total <= 0) return '工时需大于 0';
        return '时薪: ' + (salary / total).toStringAsFixed(2) + ' 元/小时' +
            '\n日薪: ' + (salary / days).toStringAsFixed(2) + ' 元/天' +
            '\n每秒: ' + (salary / total / 3600).toStringAsFixed(4) + ' 元';
      });

    // ---------- 搜索 ----------
    case 'DiskSearch':
    case 'PanMaster':
    case 'ZhuyunsoSearchV2':
    case 'Lanzou':
    case 'LanzouUrl':
    case 'AtlasParse':
      return const ResourceSearchPage();
    case 'Browser':
    case 'GameBrowser':
    case 'VideoParseBrowser':
    case 'Search':
    case 'AppSearch':
      return _web(label, _bing);
    case 'GameSearch':
      return _web('游戏搜索', 'https://www.bing.com/search?q={q}+游戏');
    case 'HotSearch':
    case 'News':
    case 'TechNews':
    case 'DailyMorningNews':
    case 'ShadiaoNews':
      return HotRankPage(title: label);
    case 'Ruozhiba':
      return _web('弱智吧', 'https://www.bing.com/search?q={q}+弱智吧');
    case 'WechatArticleParser':
      return TextFeedPage(
        title: label,
        endpoint: 'https://api.yujn.cn/api/weixin.php?url={q}',
        hint: '粘贴 mp.weixin.qq.com 链接',
        needQuery: true,
      );
    case 'Sniff':
      return _uns('抓包', '原版用 VPNService 建本地代理抓包，iOS 沙盒不允许 App 自建 VPN 抓包。',
          '用 Mac 上的 Charles / mitmproxy 配合手机代理设置。');

    // ---------- 影音 ----------
    case 'Player':
      return VideoHubPage(title: label);
    case 'MusicSearch':
    case 'CloudMusicParse':
    case 'QishuiMusicParse':
      return AudioLibPage(title: label);
    case 'MovieSearch':
    case 'MovieDetails':
    case 'VipVideo':
      return VipParsePage(title: label);
    case 'ShortVideo':
      return ShortVideoParsePage(title: label);
    case 'ShortVideoTest':
      return ShortVideoParsePage(title: label, mode: 'multi');
    case 'M3u8ToMp4':
      return M3u8DownloadPage(title: label);
    case 'Iptv':
      return IptvPage(title: label);
    case 'MovieQuotes':
      return _list('台词', kQuotes);
    case 'Decibel':
      return _uns('分贝仪', '需要实时采集麦克风并算 RMS，原版用 AudioRecord；iOS 侧要接 AVAudioEngine，目前未接。',
          '可在「音乐播放」里验证音频链路。');
    case 'VideoCompress':
      return VideoProcessPage(title: label, action: 'compress', hint: 'H.264 重编码，CRF 越小越清晰、体积越大');
    case 'VideoFormatConversion':
      return VideoProcessPage(title: label, action: 'convert', hint: '统一转成 H.264 + AAC 的 mp4，兼容性最好');
    case 'VideoMerge':
      return VideoProcessPage(title: label, action: 'merge', hint: '先选一个视频作为主文件；多文件合并建议按顺序分别处理后拼接');
    case 'VideoSplit':
      return VideoProcessPage(title: label, action: 'split', hint: '按 60 秒自动切段，输出 part_001.mp4 起');
    case 'VideoCropping':
      return VideoProcessPage(title: label, action: 'crop', hint: '自动把宽高修正为偶数，避免解码花屏');
    case 'VideoEdit':
      return VideoProcessPage(title: label, action: 'headtail', hint: '截取前 30 秒，适合做片头片尾');
    case 'AdjustVideoSpeed':
      return VideoProcessPage(title: label, action: 'speed', hint: '变速同时用 atempo 保持音调');
    case 'Video2Gif':
      return VideoProcessPage(title: label, action: 'gif', hint: '取前 10 秒、10fps、480 宽，体积可控');
    case 'ExtractAudio':
      return VideoProcessPage(title: label, action: 'audio', hint: '抽取音频为 m4a（AAC 192k）');
    case 'AudioCompression':
      return VideoProcessPage(title: label, action: 'audio', hint: '重新编码音频降低码率');
    case 'VideoFrameExtraction':
      return VideoProcessPage(title: label, action: 'frame', hint: '每秒抽 1 帧，存为 frame_001.jpg 起');
    case 'VideoVolumeBooster':
      return VideoProcessPage(title: label, action: 'volume', hint: '音量倍数建议 1.5–2.0，过大破音');
    case 'VideoBatchHeadTail':
      return VideoProcessPage(title: label, action: 'headtail', hint: '批量片头处理：先处理一个，其余按同参数执行');
    case 'VideoToText':
      return VideoProcessPage(title: label, action: 'audio', hint: '先抽出音轨，再复制到「文字识别」类工具转文字');
    case 'RandomVoice':
    case 'Sing':
      return _uns(label, '原版调用 TTS / 录音合成，iOS 侧未接 AVSpeechSynthesizer。');

    // ---------- 其他 ----------
    case 'DeviceInfo':
    case 'BatteryStatus':
      return DeviceInfoPage(title: label);
    case 'AppManager':
    case 'AppDetails':
    case 'Apk1':
      return _uns('应用管理', 'iOS 不允许枚举已安装应用，也无法安装 APK。');
    case 'EyeProtection':
      return _uns('护眼', '原版靠系统悬浮窗（SYSTEM_ALERT_WINDOW）盖一层滤镜，iOS 没有全局悬浮窗权限。',
          '用系统「显示与亮度 → 夜览 / 色彩滤镜」。');
    case 'CallSimulation':
    case 'CallSimulationCallUi':
    case 'NewMessage':
    case 'WechatSimulation':
    case 'QqBind':
      return _uns(label, '模拟来电/微信界面依赖 Android 的通话与通知权限，iOS 无法伪造系统级来电界面。');
    case 'HiddenCameraDetector':
    case 'MetalDetector':
      return _uns(label, '需要磁力计读取磁场强度，iOS 侧刚接 CoreMotion 才能做。');
    case 'Screen':
      return _uns('屏幕工具', '屏幕坏点/触控测试在 iOS 上意义有限（App 只能测自己这块画布）。');
    case 'PhoneHome':
      return _uns('手机主页', '原版是桌面启动器替代品，iOS 没有启动器概念。');
    case 'AddTeamAssignmentActvivty':
      return _store('团队任务', 'team_task');
    case 'Piano':
      return _uns('钢琴', '需要低延迟音频合成（原版用 SoundPool），iOS 侧要接 AVAudioUnitSampler。');
    case 'WoodenFish':
      return MarqueePage(title: label);
    case 'Scoreboard':
      return _store('记分板', 'score_board');
    case 'TodayWife':
    case 'GirlfriendScore':
    case 'BuyerWelfare':
      return GalleryToolPage(title: label, keyword: _kwFor(label), source: _srcFor(label));
    case 'Brains':
      return _list('脑筋急转弯', kBrains);
    case 'RumorRefutation':
      return _web('谣言粉碎', _bing + '+辟谣');
    case 'Cookbook':
      return _web('菜谱', 'https://www.bing.com/search?q={q}+做法');
    case 'CityTravelRoutes':
      return _web('城市出行', 'https://www.bing.com/search?q={q}+地铁+公交');
    case 'TrademarkRegistration':
      return _web('商标注册', _bing + '+商标注册');
    case 'FontSize':
      return _calc('字号换算', [
        ['pt', '14', ''],
      ], (v) {
        final pt = _d(v, 'pt', 14);
        return 'pt: ' + pt.toString() +
            '\npx(1x): ' + pt.toString() +
            '\npx(2x): ' + (pt * 2).toString() +
            '\npx(3x): ' + (pt * 3).toString();
      });
    case 'GeneratorContainer':
    case 'MoreGeneral':
      return const OriginalToolsPage();
    case 'CategoryEdit':
    case 'History':
      return _store(label, 'misc_' + a);
  }

  // 未显式命中的，按分类兜底
  switch (cat) {
    case '图片':
      return _img(label, '压缩 缩放 调色');
    case '文本':
      return _txt(label, ['Base64 编码', 'Base64 解码', '字数统计', 'JSON 格式化']);
    case '生活':
      return _calc(label, [
        ['数值 A', '1', ''],
        ['数值 B', '2', ''],
      ], (v) {
        final x = _d(v, '数值 A');
        final y = _d(v, '数值 B');
        return 'A+B = ' + (x + y).toString() + '\nA*B = ' + (x * y).toString();
      });
    case '搜索':
      return _web(label, _bing);
    case '影音':
      return const VideoPlayerPage();
    default:
      return _web(label, _bing);
  }
}

int randomSeed() => Random().nextInt(1 << 31);
