import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../core/widgets.dart';

class _TextTool extends StatefulWidget {
  final String title;
  final String subtitle;
  final String hint;
  final String action;
  final Future<String> Function(String input) run;
  final bool multiline;
  const _TextTool({
    required this.title,
    required this.subtitle,
    required this.hint,
    required this.action,
    required this.run,
    this.multiline = true,
  });


  @override
  State<_TextTool> createState() => _TextToolState();
}

class _TextToolState extends State<_TextTool> {
  final ctrl = TextEditingController();
  String out = '';
  bool busy = false;

  @override
  void dispose() {
    ctrl.dispose();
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
            title: '输入',
            child: TextField(
              controller: ctrl,
              maxLines: widget.multiline ? 6 : 1,
              decoration: InputDecoration(hintText: widget.hint),
            ),
          ),
          SectionCard(
            child: PrimaryButton(
              label: widget.action,
              busy: busy,
              onTap: () async {
                setState(() => busy = true);
                try {
                  final r = await widget.run(ctrl.text);
                  setState(() => out = r);
                } catch (e) {
                  setState(() => out = '出错: ' + e.toString());
                } finally {
                  if (mounted) setState(() => busy = false);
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

class Base64Page extends StatelessWidget {
  const Base64Page({super.key});
  @override
  Widget build(BuildContext context) {
    return _TextTool(
      title: 'Base64',
      subtitle: '自动判断编码 / 解码',
      hint: '输入文本或 Base64',
      action: '转换',
      run: (s) async {
        final t = s.trim();
        if (t.isEmpty) return '请输入内容';
        final isB64 = RegExp(r'^[A-Za-z0-9+/=\s]+$').hasMatch(t) && t.length % 4 == 0;
        if (isB64) {
          try {
            return utf8.decode(base64Decode(t));
          } catch (_) {}
        }
        return base64Encode(utf8.encode(s));
      },
    );
  }
}

const Map<String, String> _morse = {
  'A': '.-', 'B': '-...', 'C': '-.-.', 'D': '-..', 'E': '.', 'F': '..-.',
  'G': '--.', 'H': '....', 'I': '..', 'J': '.---', 'K': '-.-', 'L': '.-..',
  'M': '--', 'N': '-.', 'O': '---', 'P': '.--.', 'Q': '--.-', 'R': '.-.',
  'S': '...', 'T': '-', 'U': '..-', 'V': '...-', 'W': '.--', 'X': '-..-',
  'Y': '-.--', 'Z': '--..', '0': '-----', '1': '.----', '2': '..---',
  '3': '...--', '4': '....-', '5': '.....', '6': '-....', '7': '--...',
  '8': '---..', '9': '----.',
};

class MorsePage extends StatelessWidget {
  const MorsePage({super.key});
  @override
  Widget build(BuildContext context) {
    return _TextTool(
      title: '摩斯电码',
      subtitle: '字母空格分隔，词用 / 分隔',
      hint: 'SOS 或 ... --- ...',
      action: '转换',
      run: (s) async {
        final t = s.trim();
        if (t.isEmpty) return '请输入内容';
        if (RegExp(r'^[.\-\s/]+$').hasMatch(t)) {
          final rev = {for (final e in _morse.entries) e.value: e.key};
          return t
              .split(RegExp(r'\s+'))
              .map((w) => w == '/' ? ' ' : (rev[w] ?? '?'))
              .join();
        }
        final buf = StringBuffer();
        for (final ch in t.toUpperCase().split('')) {
          if (ch == ' ') {
            buf.write('/ ');
          } else {
            buf.write((_morse[ch] ?? '') + ' ');
          }
        }
        return buf.toString().trim();
      },
    );
  }
}

String rc4(String key, String data) {
  final s = List<int>.generate(256, (i) => i);
  var j = 0;
  for (var i = 0; i < 256; i++) {
    j = (j + s[i] + key.codeUnitAt(i % key.length)) & 0xff;
    final t = s[i];
    s[i] = s[j];
    s[j] = t;
  }
  var i = 0;
  j = 0;
  final out = <int>[];
  for (final b in utf8.encode(data)) {
    i = (i + 1) & 0xff;
    j = (j + s[i]) & 0xff;
    final t = s[i];
    s[i] = s[j];
    s[j] = t;
    out.add(b ^ s[(s[i] + s[j]) & 0xff]);
  }
  return String.fromCharCodes(out);
}

class Rc4Page extends StatefulWidget {
  const Rc4Page({super.key});
  @override
  State<Rc4Page> createState() => _Rc4State();
}

class _Rc4State extends State<Rc4Page> {
  final keyCtrl = TextEditingController(text: 'xiaomiao');
  final txtCtrl = TextEditingController();
  String out = '';

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: 'RC4 加解密',
      subtitle: '对称流加密，同一操作加/解密',
      body: Column(
        children: [
          SectionCard(
            title: '密钥',
            child: TextField(controller: keyCtrl, decoration: const InputDecoration(hintText: '密钥')),
          ),
          SectionCard(
            title: '内容',
            child: TextField(
              controller: txtCtrl,
              maxLines: 6,
              decoration: const InputDecoration(hintText: '原文或密文（HEX 输出见结果）'),
            ),
          ),
          SectionCard(
            child: Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: 'RC4 处理',
                    onTap: () {
                      final r = rc4(keyCtrl.text, txtCtrl.text);
                      setState(() {
                        out = '字符结果: ' + r + '\nHEX: ' +
                            r.codeUnits.map((e) => e.toRadixString(16).padLeft(2, '0')).join();
                      });
                    },
                  ),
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

class HashPage extends StatefulWidget {
  const HashPage({super.key});
  @override
  State<HashPage> createState() => _HashState();
}

class _HashState extends State<HashPage> {
  final ctrl = TextEditingController();
  String out = '';

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '哈希计算',
      body: Column(
        children: [
          SectionCard(
            title: '输入',
            child: TextField(controller: ctrl, maxLines: 5, decoration: const InputDecoration(hintText: '待计算文本')),
          ),
          SectionCard(
            child: PrimaryButton(
              label: '计算 MD5 / SHA1 / SHA256',
              onTap: () {
                final bytes = utf8.encode(ctrl.text);
                setState(() {
                  out = 'MD5    : ' + md5.convert(bytes).toString() +
                      '\nSHA1   : ' + sha1.convert(bytes).toString() +
                      '\nSHA256 : ' + sha256.convert(bytes).toString();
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

class TextReplacePage extends StatefulWidget {
  const TextReplacePage({super.key});
  @override
  State<TextReplacePage> createState() => _ReplaceState();
}

class _ReplaceState extends State<TextReplacePage> {
  final src = TextEditingController();
  final find = TextEditingController();
  final rep = TextEditingController();
  String out = '';

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '文本替换',
      body: Column(
        children: [
          SectionCard(title: '原文', child: TextField(controller: src, maxLines: 6)),
          SectionCard(
            title: '替换规则',
            child: Column(
              children: [
                TextField(controller: find, decoration: const InputDecoration(labelText: '查找')),
                const SizedBox(height: 8),
                TextField(controller: rep, decoration: const InputDecoration(labelText: '替换为')),
              ],
            ),
          ),
          SectionCard(
            child: PrimaryButton(
              label: '执行替换',
              onTap: () {
                final count = find.text.isEmpty ? 0 : find.text.allMatches(src.text).length;
                setState(() {
                  out = '替换 ' + count.toString() + ' 处\n\n' + src.text.replaceAll(find.text, rep.text);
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

class PasswordPage extends StatefulWidget {
  const PasswordPage({super.key});
  @override
  State<PasswordPage> createState() => _PwdState();
}

class _PwdState extends State<PasswordPage> {
  double len = 16;
  bool upper = true;
  bool lower = true;
  bool digit = true;
  bool symbol = false;
  String out = '';

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: '随机密码',
      body: Column(
        children: [
          SectionCard(
            title: '长度',
            child: Row(
              children: [
                Expanded(
                  child: Slider(
                    value: len,
                    min: 6,
                    max: 64,
                    divisions: 58,
                    label: len.round().toString(),
                    onChanged: (v) => setState(() => len = v),
                  ),
                ),
                Text(len.round().toString()),
              ],
            ),
          ),
          SectionCard(
            title: '字符集',
            child: Column(
              children: [
                SwitchListTile(title: const Text('大写字母'), value: upper, onChanged: (v) => setState(() => upper = v)),
                SwitchListTile(title: const Text('小写字母'), value: lower, onChanged: (v) => setState(() => lower = v)),
                SwitchListTile(title: const Text('数字'), value: digit, onChanged: (v) => setState(() => digit = v)),
                SwitchListTile(title: const Text('符号'), value: symbol, onChanged: (v) => setState(() => symbol = v)),
              ],
            ),
          ),
          SectionCard(
            child: PrimaryButton(
              label: '生成',
              onTap: () {
                var pool = '';
                if (upper) pool += 'ABCDEFGHJKLMNPQRSTUVWXYZ';
                if (lower) pool += 'abcdefghijkmnpqrstuvwxyz';
                if (digit) pool += '23456789';
                if (symbol) pool += '!@#\$%^&*-_=+';
                if (pool.isEmpty) pool = 'abcdefghijklmnopqrstuvwxyz';
                final rnd = Random.secure();
                setState(() {
                  out = List.generate(len.round(), (_) => pool[rnd.nextInt(pool.length)]).join();
                });
              },
            ),
          ),
          if (out.isNotEmpty) OutBox(text: out, title: '结果'),
        ],
      ),
    );
  }
}
