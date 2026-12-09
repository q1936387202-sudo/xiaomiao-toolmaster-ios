import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomiao_ios/app.dart';

void main() {
  testWidgets('app builds', (WidgetTester tester) async {
    await tester.pumpWidget(const XiaomiaoApp());
    expect(find.text('小喵工具大师'), findsWidgets);
  });
}
