import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/widgets.dart';

class BmiPage extends StatefulWidget {
  const BmiPage({super.key});
  @override
  State<BmiPage> createState() => _BmiState();
}

class _BmiState extends State<BmiPage> {
  final hCtrl = TextEditingController(text: '175');
  final wCtrl = TextEditingController(text: '70');
  String out = '';

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: 'BMI 计算',
      body: Column(
        children: [
          SectionCard(
            title: '身高 / 体重',
            child: Row(
              children: [
                Expanded(child: TextField(controller: hCtrl, decoration: const InputDecoration(labelText: '身高 cm'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: wCtrl, decoration: const InputDecoration(labelText: '体重 kg'))),
              ],
            ),
          ),
          SectionCard(
            child: PrimaryButton(
              label: '计算',
              onTap: () {
                final h = double.tryParse(hCtrl.text) ?? 0;
                final w = double.tryParse(wCtrl.text) ?? 0;
                if (h <= 0 || w <= 0) {
                  toast(context, '请输入有效数值');
                  return;
                }
                final bmi = w / pow(h / 100, 2);
                String level;
                if (bmi < 18.5) {
                  level = '偏瘦';
                } else if (bmi < 24) {
                  level = '正常';
                } else if (bmi < 28) {
                  level = '超重';
                } else {
                  level = '肥胖';
                }
                setState(() {
                  out = 'BMI: ' + bmi.toStringAsFixed(2) + '\n等级: ' + level +
                      '\n标准体重: ' + (22 * pow(h / 100, 2)).toStringAsFixed(1) + ' kg';
                });
              },
            ),
          ),
          if (out.isNotEmpty) OutBox(text: out),
        ],
      ),
    );
  }
}

class WorkdayPage extends StatefulWidget {
  const WorkdayPage({super.key});
  @override
  State<WorkdayPage> createState() => _WorkdayState();
}

class _WorkdayState extends State<WorkdayPage> {
  DateTime start = DateTime.now();
  DateTime end = DateTime.now().add(const Duration(days: 30));
  String out = '';

  Future<void> _pick(bool isStart) async {
    final d = await showDatePicker(
      context: context,
      initialDate: isStart ? start : end,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d == null) return;
    setState(() {
      if (isStart) {
        start = d;
      } else {
        end = d;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    String fmt(DateTime d) =>
        d.year.toString() + '-' + d.month.toString().padLeft(2, '0') + '-' + d.day.toString().padLeft(2, '0');
    return ToolScaffold(
      title: '工作日计算',
      subtitle: '按周一至周五统计（不含法定节假日调休）',
      body: Column(
        children: [
          SectionCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('开始日期'),
                  trailing: Text(fmt(start)),
                  onTap: () => _pick(true),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('结束日期'),
                  trailing: Text(fmt(end)),
                  onTap: () => _pick(false),
                ),
              ],
            ),
          ),
          SectionCard(
            child: PrimaryButton(
              label: '计算',
              onTap: () {
                final a = start.isBefore(end) ? start : end;
                final b = start.isBefore(end) ? end : start;
                var total = 0;
                var work = 0;
                var d = DateTime(a.year, a.month, a.day);
                final last = DateTime(b.year, b.month, b.day);
                while (!d.isAfter(last)) {
                  total++;
                  if (d.weekday <= 5) work++;
                  d = d.add(const Duration(days: 1));
                }
                setState(() {
                  out = '区间总天数: ' + total.toString() +
                      '\n工作日: ' + work.toString() +
                      '\n休息日: ' + (total - work).toString() +
                      '\n相差自然日: ' + last.difference(DateTime(a.year, a.month, a.day)).inDays.toString();
                });
              },
            ),
          ),
          if (out.isNotEmpty) OutBox(text: out),
        ],
      ),
    );
  }
}

class UnitPage extends StatefulWidget {
  const UnitPage({super.key});
  @override
  State<UnitPage> createState() => _UnitState();
}

class _UnitState extends State<UnitPage> {
  final ctrl = TextEditingController(text: '1');
  String kind = '长度';
  String from = '米';
  String to = '厘米';
  String out = '';

  static const Map<String, Map<String, double>> _units = {
    '长度': {'毫米': 0.001, '厘米': 0.01, '米': 1, '千米': 1000, '英寸': 0.0254, '英尺': 0.3048},
    '重量': {'克': 0.001, '千克': 1, '吨': 1000, '斤': 0.5, '磅': 0.4536},
    '面积': {'平方米': 1, '平方厘米': 0.0001, '亩': 666.67, '公顷': 10000},
    '数据': {'B': 1, 'KB': 1024, 'MB': 1048576, 'GB': 1073741824, 'TB': 1099511627776},
  };

  @override
  Widget build(BuildContext context) {
    final units = _units[kind]!.keys.toList();
    if (!units.contains(from)) from = units.first;
    if (!units.contains(to)) to = units.last;
    return ToolScaffold(
      title: '单位换算',
      body: Column(
        children: [
          SectionCard(
            child: Wrap(
              spacing: 8,
              children: _units.keys
                  .map((e) => ChoiceChip(
                        label: Text(e),
                        selected: kind == e,
                        onSelected: (_) => setState(() {
                          kind = e;
                          from = _units[e]!.keys.first;
                          to = _units[e]!.keys.last;
                        }),
                      ))
                  .toList(),
            ),
          ),
          SectionCard(
            child: Column(
              children: [
                TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '数值')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: from,
                        items: units.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                        onChanged: (v) => setState(() => from = v ?? from),
                      ),
                    ),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('→')),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: to,
                        items: units.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                        onChanged: (v) => setState(() => to = v ?? to),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SectionCard(
            child: PrimaryButton(
              label: '换算',
              onTap: () {
                final v = double.tryParse(ctrl.text);
                if (v == null) {
                  toast(context, '请输入数字');
                  return;
                }
                final base = v * _units[kind]![from]!;
                final res = base / _units[kind]![to]!;
                setState(() {
                  out = ctrl.text + from + ' = ' + res.toStringAsPrecision(8) + to;
                });
              },
            ),
          ),
          if (out.isNotEmpty) OutBox(text: out),
        ],
      ),
    );
  }
}

class StopwatchPage extends StatefulWidget {
  const StopwatchPage({super.key});
  @override
  State<StopwatchPage> createState() => _SwState();
}

class _SwState extends State<StopwatchPage> {
  final Stopwatch sw = Stopwatch();
  final List<String> laps = [];
  Timer? timer;

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  String fmt() {
    final ms = sw.elapsedMilliseconds;
    final m = ms ~/ 60000;
    final s = (ms % 60000) ~/ 1000;
    final cs = (ms % 1000) ~/ 10;
    return m.toString().padLeft(2, '0') + ':' + s.toString().padLeft(2, '0') + '.' + cs.toString().padLeft(2, '0');
  }

  void tick() {
    timer?.cancel();
    timer = Timer.periodic(const Duration(milliseconds: 60), (_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '秒表',
      body: Column(
        children: [
          SectionCard(
            child: Center(
              child: Text(
                fmt(),
                style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w300, letterSpacing: 2),
              ),
            ),
          ),
          SectionCard(
            child: Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: sw.isRunning ? '暂停' : '开始',
                    onTap: () {
                      setState(() {
                        if (sw.isRunning) {
                          sw.stop();
                        } else {
                          sw.start();
                          tick();
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      if (sw.isRunning) laps.add(fmt());
                    }),
                    child: const Text('计次'),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  onPressed: () => setState(() {
                    sw.reset();
                    laps.clear();
                  }),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          if (laps.isNotEmpty)
            OutBox(title: '计次记录', text: laps.asMap().entries.map((e) => '第' + (e.key + 1).toString() + '次  ' + e.value).join('\n')),
        ],
      ),
    );
  }
}

class CountdownPage extends StatefulWidget {
  const CountdownPage({super.key});
  @override
  State<CountdownPage> createState() => _CdState();
}

class _CdState extends State<CountdownPage> {
  int total = 60;
  int left = 60;
  Timer? timer;

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '倒计时',
      body: Column(
        children: [
          SectionCard(
            child: Center(
              child: Text(
                (left ~/ 60).toString().padLeft(2, '0') + ':' + (left % 60).toString().padLeft(2, '0'),
                style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w300),
              ),
            ),
          ),
          SectionCard(
            title: '时长（秒）',
            child: Row(
              children: [
                Expanded(
                  child: Slider(
                    value: total.toDouble(),
                    min: 10,
                    max: 3600,
                    divisions: 359,
                    label: total.toString(),
                    onChanged: (v) => setState(() {
                      total = v.round();
                      left = total;
                    }),
                  ),
                ),
                Text(total.toString()),
              ],
            ),
          ),
          SectionCard(
            child: Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: '开始',
                    onTap: () {
                      timer?.cancel();
                      setState(() => left = total);
                      timer = Timer.periodic(const Duration(seconds: 1), (t) {
                        if (!mounted) return;
                        setState(() => left--);
                        if (left <= 0) {
                          t.cancel();
                          toast(context, '时间到');
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      timer?.cancel();
                      left = total;
                    }),
                    child: const Text('重置'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RandomPage extends StatefulWidget {
  const RandomPage({super.key});
  @override
  State<RandomPage> createState() => _RndState();
}

class _RndState extends State<RandomPage> {
  final minCtrl = TextEditingController(text: '1');
  final maxCtrl = TextEditingController(text: '100');
  final countCtrl = TextEditingController(text: '1');
  String out = '';

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '随机数',
      body: Column(
        children: [
          SectionCard(
            child: Row(
              children: [
                Expanded(child: TextField(controller: minCtrl, decoration: const InputDecoration(labelText: '最小'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: maxCtrl, decoration: const InputDecoration(labelText: '最大'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: countCtrl, decoration: const InputDecoration(labelText: '个数'))),
              ],
            ),
          ),
          SectionCard(
            child: PrimaryButton(
              label: '生成',
              onTap: () {
                final a = int.tryParse(minCtrl.text) ?? 1;
                final b = int.tryParse(maxCtrl.text) ?? 100;
                final n = int.tryParse(countCtrl.text) ?? 1;
                final lo = a < b ? a : b;
                final hi = a < b ? b : a;
                final rnd = Random();
                setState(() {
                  out = List.generate(n, (_) => (lo + rnd.nextInt(hi - lo + 1)).toString()).join('  ');
                });
              },
            ),
          ),
          if (out.isNotEmpty) OutBox(text: out),
        ],
      ),
    );
  }
}
