import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

/// 内置浏览器 / 搜索类工具：给一个 URL 模板，把关键词填进去。
class WebToolPage extends StatefulWidget {
  final String title;
  final String urlTemplate; // 用 {q} 占位关键词
  final String hint;
  final bool needQuery;
  const WebToolPage({
    super.key,
    required this.title,
    required this.urlTemplate,
    this.hint = '搜索关键词',
    this.needQuery = true,
  });

  @override
  State<WebToolPage> createState() => _WebState();
}

class _WebState extends State<WebToolPage> {
  final ctrl = TextEditingController();
  WebViewController? controller;
  bool loading = false;

  void go(String q) {
    final url = widget.urlTemplate.replaceAll('{q}', Uri.encodeComponent(q));
    final c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0E0E12))
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) => setState(() => loading = true),
        onPageFinished: (_) => setState(() => loading = false),
      ))
      ..loadRequest(Uri.parse(url));
    setState(() => controller = c);
  }

  @override
  void initState() {
    super.initState();
    if (!widget.needQuery) go('');
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ToolScaffold(
      title: widget.title,
      body: Column(
        children: [
          if (widget.needQuery)
            SectionCard(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: ctrl,
                      decoration: InputDecoration(hintText: widget.hint),
                      onSubmitted: (v) => go(v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: () => go(ctrl.text), child: const Text('打开')),
                ],
              ),
            ),
          if (loading) const LinearProgressIndicator(minHeight: 2),
          if (c != null)
            SizedBox(
              height: 520,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: WebViewWidget(controller: c),
              ),
            )
          else
            const SectionCard(
              child: Text('输入关键词后加载网页。部分站点在 App 内会限制加载，可长按复制到浏览器打开。',
                  style: TextStyle(fontSize: 12, color: AppTheme.textDim, height: 1.6)),
            ),
        ],
      ),
    );
  }
}
