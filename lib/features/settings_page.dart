import 'package:flutter/material.dart';

import '../core/registry.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/original_tools.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ready = kTools.where((e) => e.ready).length;
    return ToolScaffold(
      title: '设置',
      body: Column(
        children: [
          SectionCard(
            title: '关于',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const InfoTile(k: '应用', v: '小喵工具大师 iOS 复刻版'),
                const InfoTile(k: '包名', v: 'com.xiaomiao.toolmaster（原版 Android 1.3.7/38）'),
                InfoTile(k: '已实现', v: ready.toString() + ' 个工具（对齐原版 222 个页面）'),
                const InfoTile(k: '引擎', v: 'Flutter + Dart image / AVPlayer / just_audio'),
              ],
            ),
          ),
          SectionCard(
            title: '数据位置',
            child: const Text(
              '所有输出文件保存在 App 沙盒 Documents/xiaomiao_out。\n'
              'Info.plist 已开启 UIFileSharingEnabled，可在「文件」App → 我的 iPhone → xiaomiao_ios 里直接取用。',
              style: TextStyle(fontSize: 12, height: 1.6, color: AppTheme.textDim),
            ),
          ),
          SectionCard(
            title: '自签安装',
            child: const Text(
              '1) 用 GitHub Actions 的 macos runner 或本地 Mac 执行 flutter build ios --release --no-codesign；\n'
              '2) 把 build/ios/iphoneos/Runner.app 打成一个 Payload/ 目录压成 .ipa；\n'
              '3) 用 Sideloadly / AltStore 签名安装（免费 Apple ID 7 天有效，开发者账号 1 年）。',
              style: TextStyle(fontSize: 12, height: 1.6, color: AppTheme.textDim),
            ),
          ),
          SectionCard(
            title: '复刻来源',
            child: const Text(
              'APK: D:\\A\\backup\\husk-apk\\小喵工具大师.apk（72.7 MB，arm64-v8a，8 个 dex，355 个 Activity）\n'
              '接口清单与网盘聚合脚本均从该 APK 提取：docs/endpoints.json、assets/js/disk_search.js',
              style: TextStyle(fontSize: 12, height: 1.6, color: AppTheme.textDim),
            ),
          ),
        ],
      ),
    );
  }
}

class OriginalToolsPage extends StatefulWidget {
  const OriginalToolsPage({super.key});
  @override
  State<OriginalToolsPage> createState() => _OrigState();
}

class _OrigState extends State<OriginalToolsPage> {
  String kw = '';
  String cat = '全部';

  @override
  Widget build(BuildContext context) {
    final cats = ['全部', '图片', '影音', '搜索', '生活', '文本', '其他'];
    final list = kOriginalTools.where((t) {
      final okCat = cat == '全部' || t.category == cat;
      final okKw = kw.isEmpty || t.label.contains(kw) || t.activity.toLowerCase().contains(kw.toLowerCase());
      return okCat && okKw;
    }).toList();
    return ToolScaffold(
      title: '原生工具清单',
      subtitle: '共 ' + kOriginalTools.length.toString() + ' 个页面，逐个接入中',
      body: Column(
        children: [
          SectionCard(
            child: TextField(
              decoration: const InputDecoration(hintText: '搜索工具名'),
              onChanged: (v) => setState(() => kw = v),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: cats
                .map((e) => ChoiceChip(
                      label: Text(e),
                      selected: cat == e,
                      onSelected: (_) => setState(() => cat = e),
                    ))
                .toList(),
          ),
          const SizedBox(height: 12),
          ...list.map((t) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(iconForCategory(t.category), size: 18, color: AppTheme.textDim),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.label, style: const TextStyle(fontSize: 13)),
                          Text(t.activity, style: const TextStyle(fontSize: 10.5, color: AppTheme.textDim)),
                        ],
                      ),
                    ),
                    Text(t.category, style: const TextStyle(fontSize: 10.5, color: AppTheme.textDim)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
