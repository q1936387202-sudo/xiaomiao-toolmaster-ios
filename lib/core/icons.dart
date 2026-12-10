import 'package:flutter/material.dart';

const Map<String, IconData> kCatIcons = {
  '图片': Icons.image_outlined,
  '资源': Icons.travel_explore,
  '文本': Icons.text_fields,
  '生活': Icons.calculate_outlined,
  '影音': Icons.play_circle_outline,
  '搜索': Icons.search,
  '其他': Icons.widgets_outlined,
};

IconData iconForCategory(String c) => kCatIcons[c] ?? Icons.widgets_outlined;
