import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

/// 通用表单计算器：字段 + 计算函数，覆盖原版大部分生活计算类工具。
class FormCalcPage extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<List<String>> fields; // [标签, 默认值, 提示]
  final String Function(Map<String, String> v) calc;
  const FormCalcPage({
    super.key,
    required this.title,
    required this.fields,
    required this.calc,
    this.subtitle = '',
  });

  @override
  State<FormCalcPage> createState() => _FCState();
}

class _FCState extends State<FormCalcPage> {
  late Map<String, TextEditingController> ctrls;
  String out = '';

  @override
  void initState() {
    super.initState();
    ctrls = {
      for (final f in widget.fields) f[0]: TextEditingController(text: f.length > 1 ? f[1] : ''),
    };
  }

  @override
  void dispose() {
    for (final c in ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: widget.subtitle,
      body: Column(
        children: [
          SectionCard(
            child: Column(
              children: widget.fields
                  .map((f) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextField(
                          controller: ctrls[f[0]],
                          keyboardType: TextInputType.text,
                          decoration: InputDecoration(labelText: f[0], hintText: f.length > 2 ? f[2] : null),
                        ),
                      ))
                  .toList(),
            ),
          ),
          SectionCard(
            child: PrimaryButton(
              label: '计算',
              onTap: () {
                final v = <String, String>{};
                ctrls.forEach((k, c) => v[k] = c.text.trim());
                try {
                  setState(() => out = widget.calc(v));
                } catch (e) {
                  setState(() => out = '计算出错: ' + e.toString());
                }
              },
            ),
          ),
          if (out.isNotEmpty) OutBox(text: out, title: '结果'),
        ],
      ),
    );
  }
}

/// 单位换算（长度 / 体积 / 重量 / 面积 / 数据 / 温度）
class UnitConvertPage extends StatefulWidget {
  final String title;
  final String kind;
  const UnitConvertPage({super.key, required this.title, required this.kind});

  @override
  State<UnitConvertPage> createState() => _UCState();
}

class _UCState extends State<UnitConvertPage> {
  final ctrl = TextEditingController(text: '1');
  late String from;
  late String to;
  String out = '';

  static const Map<String, Map<String, double>> tables = {
    '长度': {'毫米': 0.001, '厘米': 0.01, '分米': 0.1, '米': 1, '千米': 1000, '英寸': 0.0254, '英尺': 0.3048, '码': 0.9144, '英里': 1609.344, '海里': 1852},
    '体积': {'毫升': 0.001, '升': 1, '立方米': 1000, '加仑(US)': 3.78541, '品脱(US)': 0.473176},
    '重量': {'毫克': 0.000001, '克': 0.001, '千克': 1, '吨': 1000, '斤': 0.5, '两': 0.05, '磅': 0.453592, '盎司': 0.0283495},
    '面积': {'平方厘米': 0.0001, '平方米': 1, '平方公里': 1000000, '亩': 666.6667, '公顷': 10000, '平方英尺': 0.092903},
    '数据': {'B': 1, 'KB': 1024, 'MB': 1048576, 'GB': 1073741824, 'TB': 1099511627776},
  };

  @override
  void initState() {
    super.initState();
    if (widget.kind == '温度') {
      from = '摄氏度';
      to = '华氏度';
    } else {
      final keys = tables[widget.kind]!.keys.toList();
      from = keys.first;
      to = keys.length > 1 ? keys[1] : keys.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    final units = widget.kind == '温度' ? ['摄氏度', '华氏度', '开尔文'] : tables[widget.kind]!.keys.toList();
    return ToolScaffold(
      title: widget.title,
      subtitle: widget.kind + '换算',
      body: Column(
        children: [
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
                double result;
                if (widget.kind == '温度') {
                  double c;
                  if (from == '摄氏度') {
                    c = v;
                  } else if (from == '华氏度') {
                    c = (v - 32) * 5 / 9;
                  } else {
                    c = v - 273.15;
                  }
                  if (to == '摄氏度') {
                    result = c;
                  } else if (to == '华氏度') {
                    result = c * 9 / 5 + 32;
                  } else {
                    result = c + 273.15;
                  }
                } else {
                  final t = tables[widget.kind]!;
                  result = v * t[from]! / t[to]!;
                }
                setState(() {
                  out = ctrl.text + ' ' + from + ' = ' + result.toStringAsPrecision(8) + ' ' + to;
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

/// 随机号码（双色球 / 大乐透 / 随机数 / 骰子）
class LottoPage extends StatefulWidget {
  final String title;
  final String mode;
  const LottoPage({super.key, required this.title, this.mode = 'ssq'});

  @override
  State<LottoPage> createState() => _LottoState();
}

class _LottoState extends State<LottoPage> {
  final rnd = Random.secure();
  String out = '';

  List<int> pick(int count, int max, {Set<int> exclude = const {}}) {
    final pool = List<int>.generate(max, (i) => i + 1).where((e) => !exclude.contains(e)).toList();
    pool.shuffle(rnd);
    final r = pool.take(count).toList()..sort();
    return r;
  }

  @override
  void initState() {
    super.initState();
    gen();
  }

  void gen() {
    if (widget.mode == 'ssq') {
      final red = pick(6, 33);
      final blue = pick(1, 16);
      setState(() => out = '红球: ' + red.map((e) => e.toString().padLeft(2, '0')).join(' ') +
          '\n蓝球: ' + blue.first.toString().padLeft(2, '0'));
    } else if (widget.mode == 'dlt') {
      final f = pick(5, 35);
      final b = pick(2, 12);
      setState(() => out = '前区: ' + f.map((e) => e.toString().padLeft(2, '0')).join(' ') +
          '\n后区: ' + b.map((e) => e.toString().padLeft(2, '0')).join(' '));
    } else if (widget.mode == 'dice') {
      setState(() => out = (rnd.nextInt(6) + 1).toString());
    } else {
      setState(() => out = (rnd.nextInt(100) + 1).toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      body: Column(
        children: [
          SectionCard(
            child: Center(
              child: Text(out, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, height: 1.8, letterSpacing: 1.5)),
            ),
          ),
          SectionCard(child: PrimaryButton(label: '摇一组', onTap: gen)),
          const SectionCard(
            child: Text('仅供娱乐，随机结果不可预测。', style: TextStyle(fontSize: 11.5, color: AppTheme.textDim)),
          ),
        ],
      ),
    );
  }
}
