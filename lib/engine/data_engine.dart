import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

final _dio = Dio(BaseOptions(
  connectTimeout: const Duration(seconds: 12),
  receiveTimeout: const Duration(seconds: 15),
  headers: {'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)'},
));

/// IP 归属地（ip-api 真实查询）
class IpInfoPage extends StatefulWidget {
  final String title;
  const IpInfoPage({super.key, required this.title});
  @override
  State<IpInfoPage> createState() => _IpState();
}

class _IpState extends State<IpInfoPage> {
  final ctrl = TextEditingController();
  Map<String, dynamic> data = {};
  bool busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    query('');
  }

  Future<void> query(String ip) async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await _dio.get('http://ip-api.com/json/' + ip + '?lang=zh-CN');
      if (r.data is Map) {
        setState(() => data = Map<String, dynamic>.from(r.data as Map));
      }
    } catch (e) {
      setState(() => err = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const keys = [
      ['query', 'IP'],
      ['country', '国家'],
      ['regionName', '地区'],
      ['city', '城市'],
      ['zip', '邮编'],
      ['timezone', '时区'],
      ['isp', '运营商'],
      ['org', '机构'],
      ['lat', '纬度'],
      ['lon', '经度'],
    ];
    return ToolScaffold(
      title: widget.title,
      subtitle: 'ip-api 实时查询',
      body: Column(
        children: [
          SectionCard(
            child: Row(
              children: [
                Expanded(
                  child: TextField(controller: ctrl, decoration: const InputDecoration(hintText: '留空查本机，或填 IP')),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: busy ? null : () => query(ctrl.text.trim()), child: const Text('查询')),
              ],
            ),
          ),
          if (busy) const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()),
          if (err.isNotEmpty) SectionCard(child: Text(err, style: const TextStyle(color: Colors.redAccent, fontSize: 12))),
          if (data.isNotEmpty)
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: keys
                    .where((k) => data[k[0]] != null)
                    .map((k) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              SizedBox(width: 64, child: Text(k[1], style: const TextStyle(fontSize: 12.5, color: AppTheme.textDim))),
                              Expanded(child: Text(data[k[0]].toString(), style: const TextStyle(fontSize: 12.5))),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

/// 天气（open-meteo，无需 key）
class WeatherPage extends StatefulWidget {
  final String title;
  const WeatherPage({super.key, required this.title});
  @override
  State<WeatherPage> createState() => _WState();
}

class _WState extends State<WeatherPage> {
  static const cities = {
    '北京': [39.90, 116.40],
    '上海': [31.23, 121.47],
    '广州': [23.13, 113.26],
    '深圳': [22.54, 114.06],
    '成都': [30.57, 104.07],
    '杭州': [30.27, 120.16],
    '武汉': [30.59, 114.30],
    '西安': [34.34, 108.94],
  };
  String city = '北京';
  Map<String, dynamic> cur = {};
  bool busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  String code2text(int c) {
    if (c == 0) return '晴';
    if (c <= 3) return '多云';
    if (c <= 48) return '雾';
    if (c <= 67) return '雨';
    if (c <= 77) return '雪';
    if (c <= 82) return '阵雨';
    if (c <= 86) return '阵雪';
    return '雷雨';
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final c = cities[city]!;
      final r = await _dio.get('https://api.open-meteo.com/v1/forecast', queryParameters: {
        'latitude': c[0],
        'longitude': c[1],
        'current': 'temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m',
        'timezone': 'Asia/Shanghai',
      });
      setState(() => cur = Map<String, dynamic>.from(r.data['current'] as Map));
    } catch (e) {
      setState(() => err = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = (cur['weather_code'] as num?)?.toInt() ?? 0;
    return ToolScaffold(
      title: widget.title,
      subtitle: 'open-meteo 实时数据',
      body: Column(
        children: [
          SectionCard(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cities.keys
                  .map((e) => ChoiceChip(
                        label: Text(e),
                        selected: city == e,
                        onSelected: (_) {
                          setState(() => city = e);
                          load();
                        },
                      ))
                  .toList(),
            ),
          ),
          if (busy) const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()),
          if (err.isNotEmpty) SectionCard(child: Text(err, style: const TextStyle(fontSize: 12, color: Colors.redAccent))),
          if (cur.isNotEmpty)
            SectionCard(
              child: Column(
                children: [
                  Text(city, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text(
                    (cur['temperature_2m']?.toString() ?? '-') + '℃',
                    style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w300),
                  ),
                  Text(code2text(code), style: const TextStyle(fontSize: 14, color: AppTheme.textDim)),
                  const SizedBox(height: 10),
                  Text(
                    '湿度 ' + (cur['relative_humidity_2m']?.toString() ?? '-') + '%   风速 ' +
                        (cur['wind_speed_10m']?.toString() ?? '-') + ' km/h',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textDim),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 汇率（frankfurter 实时数据）
class FxPage extends StatefulWidget {
  final String title;
  const FxPage({super.key, required this.title});
  @override
  State<FxPage> createState() => _FxState();
}

class _FxState extends State<FxPage> {
  final ctrl = TextEditingController(text: '100');
  String from = 'USD';
  String to = 'CNY';
  String out = '';
  bool busy = false;

  Future<void> convert() async {
    setState(() => busy = true);
    try {
      final r = await _dio.get('https://api.frankfurter.app/latest', queryParameters: {'from': from, 'to': to});
      final rate = (r.data['rates'] as Map)[to];
      final v = double.tryParse(ctrl.text) ?? 0;
      setState(() {
        out = v.toString() + ' ' + from + ' = ' + (v * (rate as num)).toStringAsFixed(2) + ' ' + to +
            '\n汇率: 1 ' + from + ' = ' + rate.toString() + ' ' + to +
            '\n日期: ' + r.data['date'].toString() + '（欧洲央行参考价）';
      });
    } catch (e) {
      setState(() => out = '查询失败: ' + e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const list = ['USD', 'CNY', 'EUR', 'JPY', 'GBP', 'HKD', 'KRW', 'AUD', 'CAD', 'SGD'];
    return ToolScaffold(
      title: widget.title,
      subtitle: 'frankfurter 实时汇率',
      body: Column(
        children: [
          SectionCard(
            child: Column(
              children: [
                TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '金额')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: from,
                        items: list.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                        onChanged: (v) => setState(() => from = v ?? from),
                      ),
                    ),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('→')),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: to,
                        items: list.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                        onChanged: (v) => setState(() => to = v ?? to),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SectionCard(child: PrimaryButton(label: '换算', busy: busy, onTap: convert)),
          if (out.isNotEmpty) OutBox(text: out),
        ],
      ),
    );
  }
}

/// 热榜（百度实时热搜）
class HotRankPage extends StatefulWidget {
  final String title;
  const HotRankPage({super.key, required this.title});
  @override
  State<HotRankPage> createState() => _HotState();
}

class _HotState extends State<HotRankPage> {
  List<List<String>> items = [];
  bool busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await _dio.get('https://top.baidu.com/api/board?platform=wise&tab=realtime');
      final cards = (r.data['data']?['cards'] as List?) ?? const [];
      final out = <List<String>>[];
      for (final card in cards) {
        final content = card['content'] as List?;
        if (content == null) continue;
        for (final group in content) {
          final list = group['content'] as List?;
          if (list == null) continue;
          for (final e in list) {
            final word = e['word'] ?? e['query'];
            if (word == null) continue;
            out.add([word.toString(), (e['hotScore'] ?? e['hotTag'] ?? '').toString(), (e['url'] ?? '').toString()]);
          }
        }
      }
      setState(() => items = out.take(50).toList());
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
      subtitle: '百度实时热搜',
      body: Column(
        children: [
          if (busy) const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()),
          if (err.isNotEmpty) SectionCard(child: Text(err, style: const TextStyle(fontSize: 12, color: Colors.redAccent))),
          ...items.asMap().entries.map((e) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    SizedBox(
                      width: 26,
                      child: Text((e.key + 1).toString(),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: e.key < 3 ? AppTheme.accent : AppTheme.textDim,
                          )),
                    ),
                    Expanded(child: Text(e.value[0], style: const TextStyle(fontSize: 13))),
                    Text(e.value[1], style: const TextStyle(fontSize: 11, color: AppTheme.textDim)),
                  ],
                ),
              )),
          SectionCard(child: OutlinedButton(onPressed: load, child: const Text('刷新'))),
        ],
      ),
    );
  }
}
