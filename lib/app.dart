import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'features/home_page.dart';

class XiaomiaoApp extends StatelessWidget {
  const XiaomiaoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '小喵工具大师',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const RootShell(),
    );
  }
}
