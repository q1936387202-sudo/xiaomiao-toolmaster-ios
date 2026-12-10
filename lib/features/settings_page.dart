import 'package:flutter/material.dart';

import '../core/icons.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/original_tools.dart';
import '../engine/resolver.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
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
                const InfoTile(k: '包名', v: 'com.xiaomiao.xiaomiaoIos'),
                InfoTile(k: '工具数', v: kOriginalTools.length.toString() + ' 个（原版 222 个全部可点开）'),
                const InfoTile(k: '引擎', v: 'Flutter + Dart image / WKWebView / AVPlayer'),
              ],
            ),
          ),
          SectionCard(
            title: '数据位置',
            child: const Text(
              '输出文件在 App 沙盒 Documents/xiaomiao_out，「文件」App → 我的 iPhone → xiaomiao_ios 里可以直接取。',
              style: TextStyle(fontSize: 12, height: 1.6, color: AppTheme.textDim),
            ),
          ),
          SectionCard(
            title: '哪些功能 iOS 做不了',
            child: const Text(
              '悬浮窗护眼、应用管理、装 APK、模拟来电、抓包、屏幕坏点检测、物理传感器（指南针/水平仪/量角器）属于 Android 独有能力，'
              '对应页面会给出说明和替代方案；视频转码类需要 ffmpeg-kit，目前未集成。',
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
    final cats = ['全部', '图片', '文本', '生活', '影音', '搜索', '其他'];
    final list = kOriginalTools.where((t) {
      final okCat = cat == '全部' || t.category == cat;
      final okKw = kw.isEmpty || t.label.contains(kw) || t.activity.toLowerCase().contains(kw.toLowerCase());
      return okCat && okKw;
    }).toList();
    return ToolScaffold(
      title: '全部工具',
      subtitle: kOriginalTools.length.toString() + ' 个页面（来自原版 APK 清单）',
      body: Column(
        children: [
          SectionCard(
            child: TextField(
              decoration: const InputDecoration(hintText: '搜索工具名 / Activity'),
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
          ...list.map((t) => InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => buildToolPageFor(t)),
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(12)),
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
                      const Icon(Icons.chevron_right, size: 16, color: AppTheme.textDim),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
