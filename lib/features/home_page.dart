import 'package:flutter/material.dart';

import '../data/original_tools.dart';
import '../engine/resolver.dart';
import '../core/icons.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'settings_page.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});
  @override
  State<RootShell> createState() => _RootState();
}

class _RootState extends State<RootShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: index,
        children: const [
          HomeTab(),
          SearchTab(),
          SettingsPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: '工具'),
          NavigationDestination(icon: Icon(Icons.travel_explore), label: '资源'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: '我的'),
        ],
      ),
    );
  }
}

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeState();
}

class _HomeState extends State<HomeTab> {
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
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppTheme.accent, AppTheme.accent2]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.pets, size: 20, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('小喵工具大师', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text('iOS 复刻版 · ' + kOriginalTools.length.toString() + ' 个工具全部可点',
                      style: const TextStyle(fontSize: 11, color: AppTheme.textDim)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            decoration: const InputDecoration(
              hintText: '搜索工具，如 压缩 / Base64 / 壁纸',
              prefixIcon: Icon(Icons.search, size: 18),
            ),
            onChanged: (v) => setState(() => kw = v),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: cats.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final c = cats[i];
                final sel = cat == c;
                final count = c == '全部' ? kOriginalTools.length : kOriginalTools.where((t) => t.category == c).length;
                return GestureDetector(
                  onTap: () => setState(() => cat = c),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? AppTheme.accent : AppTheme.card,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Text(c + ' ' + count.toString(),
                        style: TextStyle(fontSize: 12.5, color: sel ? Colors.white : Colors.white70)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 14,
              childAspectRatio: 0.8,
            ),
            itemCount: list.length,
            itemBuilder: (ctx, i) {
              final t = list[i];
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => buildToolPageFor(t)),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppTheme.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF26262E)),
                      ),
                      child: Icon(iconForCategory(t.category), size: 24, color: AppTheme.accent),
                    ),
                    const SizedBox(height: 6),
                    Text(t.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5)),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OriginalToolsPage())),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(14)),
              child: const Row(
                children: [
                  Icon(Icons.apps, size: 18, color: AppTheme.accent),
                  SizedBox(width: 10),
                  Expanded(child: Text('按分类浏览全部工具', style: TextStyle(fontSize: 13))),
                  Icon(Icons.chevron_right, size: 18, color: AppTheme.textDim),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SearchTab extends StatelessWidget {
  const SearchTab({super.key});

  @override
  Widget build(BuildContext context) {
    final list = kOriginalTools.where((t) => t.category == '搜索').toList();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('资源与搜索', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          ...list.map((t) => InkWell(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => buildToolPageFor(t))),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF23232B)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.travel_explore, size: 20, color: AppTheme.accent),
                      const SizedBox(width: 12),
                      Expanded(child: Text(t.label, style: const TextStyle(fontSize: 14))),
                      const Icon(Icons.chevron_right, size: 18, color: AppTheme.textDim),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
