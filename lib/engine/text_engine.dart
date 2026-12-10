import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

const Map<String, String> kMorse = {
  'A': '.-', 'B': '-...', 'C': '-.-.', 'D': '-..', 'E': '.', 'F': '..-.',
  'G': '--.', 'H': '....', 'I': '..', 'J': '.---', 'K': '-.-', 'L': '.-..',
  'M': '--', 'N': '-.', 'O': '---', 'P': '.--.', 'Q': '--.-', 'R': '.-.',
  'S': '...', 'T': '-', 'U': '..-', 'V': '...-', 'W': '.--', 'X': '-..-',
  'Y': '-.--', 'Z': '--..', '0': '-----', '1': '.----', '2': '..---',
  '3': '...--', '4': '....-', '5': '.....', '6': '-....', '7': '--...',
  '8': '---..', '9': '----.',
};

String rc4crypt(String key, String data) {
  final k = key.isEmpty ? 'xiaomiao' : key;
  final s = List<int>.generate(256, (i) => i);
  var j = 0;
  for (var i = 0; i < 256; i++) {
    j = (j + s[i] + k.codeUnitAt(i % k.length)) & 0xff;
    final t = s[i];
    s[i] = s[j];
    s[j] = t;
  }
  var a = 0;
  j = 0;
  final out = <int>[];
  for (final b in utf8.encode(data)) {
    a = (a + 1) & 0xff;
    j = (j + s[a]) & 0xff;
    final t = s[a];
    s[a] = s[j];
    s[j] = t;
    out.add(b ^ s[(s[a] + s[j]) & 0xff]);
  }
  return String.fromCharCodes(out);
}

/// 文本类工具通用引擎：一个输入框 + 一组可切换的算子。
class GenericTextPage extends StatefulWidget {
  final String title;
  final List<String> ops;
  final String hint;
  const GenericTextPage({super.key, required this.title, this.ops = const [], this.hint = '输入文本'});

  @override
  State<GenericTextPage> createState() => _GTxtState();
}

class _GTxtState extends State<GenericTextPage> {
  final ctrl = TextEditingController();
  final ctrl2 = TextEditingController();
  String op = '';
  String out = '';

  @override
  void initState() {
    super.initState();
    op = widget.ops.isNotEmpty ? widget.ops.first : 'Base64 编码';
    ctrl2.text = 'xiaomiao';
  }

  @override
  void dispose() {
    ctrl.dispose();
    ctrl2.dispose();
    super.dispose();
  }

  String apply(String s) {
    final t = s;
    switch (op) {
      case 'Base64 编码':
        return base64Encode(utf8.encode(t));
      case 'Base64 解码':
        try {
          return utf8.decode(base64Decode(t.trim()));
        } catch (_) {
          return '不是合法的 Base64';
        }
      case 'URL 编码':
        return Uri.encodeComponent(t);
      case 'URL 解码':
        return Uri.decodeComponent(t);
      case '摩斯编码':
        return t
            .toUpperCase()
            .split('')
            .map((c) => c == ' ' ? '/' : (kMorse[c] ?? ''))
            .where((e) => e.isNotEmpty)
            .join(' ');
      case '摩斯解码':
        final rev = {for (final e in kMorse.entries) e.value: e.key};
        return t
            .split(RegExp(r'\s+'))
            .map((w) => w == '/' ? ' ' : (rev[w] ?? '?'))
            .join();
      case 'RC4 加密':
        final r = rc4crypt(ctrl2.text, t);
        return r + '\n\nHEX: ' + r.codeUnits.map((e) => e.toRadixString(16).padLeft(2, '0')).join();
      case 'RC4 解密':
        return rc4crypt(ctrl2.text, t);
      case 'MD5':
        return md5.convert(utf8.encode(t)).toString();
      case 'SHA1':
        return sha1.convert(utf8.encode(t)).toString();
      case 'SHA256':
        return sha256.convert(utf8.encode(t)).toString();
      case '大写':
        return t.toUpperCase();
      case '小写':
        return t.toLowerCase();
      case '去重（按行）':
        final seen = <String>{};
        return t.split('\n').where((l) => seen.add(l.trim())).join('\n');
      case '字数统计':
        final chars = t.replaceAll(RegExp(r'\s'), '').length;
        final cjk = RegExp(r'[\u4e00-\u9fa5]').allMatches(t).length;
        final words = t.trim().isEmpty ? 0 : t.trim().split(RegExp(r'\s+')).length;
        return '字符(不含空白): ' + chars.toString() +
            '\n中文字: ' + cjk.toString() +
            '\n词数: ' + words.toString() +
            '\n行数: ' + (t.isEmpty ? 0 : t.split('\n').length).toString();
      case 'JSON 格式化':
        try {
          return const JsonEncoder.withIndent('  ').convert(jsonDecode(t));
        } catch (e) {
          return '不是合法 JSON: ' + e.toString();
        }
      case '反转':
        return String.fromCharCodes(t.runes.toList().reversed);
      case 'Unicode 转义':
        return t.runes.map((r) => '\\u' + r.toRadixString(16).padLeft(4, '0')).join();
      case 'UTF-8 HEX':
        return utf8.encode(t).map((e) => e.toRadixString(16).padLeft(2, '0')).join(' ').toUpperCase();
      case '文本替换':
        return t.replaceAll(ctrl2.text, '');
      default:
        return t;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: widget.title,
      subtitle: '文本处理',
      body: Column(
        children: [
          SectionCard(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.ops
                  .map((e) => ChoiceChip(
                        label: Text(e, style: const TextStyle(fontSize: 12)),
                        selected: op == e,
                        onSelected: (_) => setState(() => op = e),
                      ))
                  .toList(),
            ),
          ),
          SectionCard(
            title: '输入',
            child: Column(
              children: [
                TextField(controller: ctrl, maxLines: 6, decoration: InputDecoration(hintText: widget.hint)),
                if (op.contains('RC4') || op == '文本替换') ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: ctrl2,
                    decoration: InputDecoration(labelText: op == '文本替换' ? '要删除的内容' : '密钥'),
                  ),
                ],
              ],
            ),
          ),
          SectionCard(
            child: PrimaryButton(
              label: '执行',
              onTap: () => setState(() => out = apply(ctrl.text)),
            ),
          ),
          if (out.isNotEmpty) OutBox(text: out, title: '结果'),
        ],
      ),
    );
  }
}

/// 本地文案类工具（情话 / 语录 / 脑筋急转弯 / 特殊符号 等）
class LocalListPage extends StatefulWidget {
  final String title;
  final List<String> data;
  final String header;
  const LocalListPage({super.key, required this.title, required this.data, this.header = ''});

  @override
  State<LocalListPage> createState() => _LLState();
}

class _LLState extends State<LocalListPage> {
  final rnd = Random();
  late int idx;

  @override
  void initState() {
    super.initState();
    idx = widget.data.isEmpty ? 0 : rnd.nextInt(widget.data.length);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data.isEmpty) {
      return ToolScaffold(
        title: widget.title,
        body: const SectionCard(
          child: Text('该工具的原版数据在服务端接口里，本地数据集待补充。', style: TextStyle(color: AppTheme.textDim)),
        ),
      );
    }
    return ToolScaffold(
      title: widget.title,
      body: Column(
        children: [
          if (widget.header.isNotEmpty)
            SectionCard(child: Text(widget.header, style: const TextStyle(fontSize: 12, color: AppTheme.textDim))),
          SectionCard(
            child: Text(
              widget.data[idx],
              style: const TextStyle(fontSize: 15, height: 1.7),
            ),
          ),
          SectionCard(
            child: Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: '换一条',
                    onTap: () => setState(() => idx = rnd.nextInt(widget.data.length)),
                  ),
                ),
                const SizedBox(width: 10),
                Text((idx + 1).toString() + '/' + widget.data.length.toString(),
                    style: const TextStyle(fontSize: 12, color: AppTheme.textDim)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
