import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// تأكدنا أن اسم المشروع moazzen_app بناءً على الأخطاء السابقة
import 'package:moazzen_app/main.dart';

void main() {
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    // بناء التطبيق
    await tester.pumpWidget(const MyApp() as Widget);

    // التأكد أن العداد يبدأ بـ 0
    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    // الضغط على زر الإضافة
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    // التأكد أن العداد أصبح 1
    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });
}

class MyApp {
  const MyApp();
}