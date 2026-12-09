import 'package:flutter/material.dart';

import '../core/registry.dart';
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
          ResourceTab(),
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
    final cats = ['全部', '图片', '资源', '文本', '生活', '影音', '其他'];
    final list = kTools.where((t) {
      final okCat = cat == '全部' || t.category == cat;
      final okKw = kw.isEmpty || t.label.contains(kw);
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
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('小喵工具大师', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text('iOS 复刻版 · 本地工具优先', style: TextStyle(fontSize: 11, color: AppTheme.textDim)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            decoration: const InputDecoration(
              hintText: '搜索工具，如 压缩 / Base64 / BMI',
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
                return GestureDetector(
                  onTap: () => setState(() => cat = c),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? AppTheme.accent : AppTheme.card,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Text(c, style: TextStyle(fontSize: 12.5, color: sel ? Colors.white : Colors.white70)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 14,
              childAspectRatio: 0.82,
            ),
            itemCount: list.length,
            itemBuilder: (ctx, i) {
              final t = list[i];
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  if (t.page == null) {
                    toast(context, '该工具尚未接入（原版对应页面可查“原生工具清单”）');
                    return;
                  }
                  Navigator.of(context).push(MaterialPageRoute(builder: t.page!));
                },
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
                      child: Icon(t.icon, size: 24, color: t.ready ? AppTheme.accent : AppTheme.textDim),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      t.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const OriginalToolsPage()),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.apps, size: 18, color: AppTheme.accent),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('查看原版 222 个工具清单', style: TextStyle(fontSize: 13)),
                  ),
                  const Icon(Icons.chevron_right, size: 18, color: AppTheme.textDim),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ResourceTab extends StatelessWidget {
  const ResourceTab({super.key});

  @override
  Widget build(BuildContext context) {
    final list = kTools.where((t) => t.category == '资源').toList();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('资源聚合', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          ...list.map((t) => InkWell(
                onTap: () {
                  if (t.page == null) {
                    toast(context, '尚未接入');
                    return;
                  }
                  Navigator.of(context).push(MaterialPageRoute(builder: t.page!));
                },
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
                      Icon(t.icon, size: 20, color: AppTheme.accent),
                      const SizedBox(width: 12),
                      Expanded(child: Text(t.label, style: const TextStyle(fontSize: 14))),
                      const Icon(Icons.chevron_right, size: 18, color: AppTheme.textDim),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: 8),
          const SectionCard(
            title: '关于这些接口',
            child: Text(
              '资源搜索对接的是原版 APK 内的真实接口（蓝奏云聚合）。\n'
              '磁力、图集、壁纸同理，全部由原版 dex 字符串表中提取，详见 docs/endpoints.json。\n'
              '部分第三方接口会随服务端调整失效，属于上游行为。',
              style: TextStyle(fontSize: 12, color: AppTheme.textDim, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}
