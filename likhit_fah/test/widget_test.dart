// test/widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// import 'package:firebase_core/firebase_core.dart'; // ✅ ลบ import นี้ออก

import 'package:likhit_fah/main.dart';

// Mock Firebase for testing (optional, but good practice for Flutter tests)
void setupFirebaseAuthMocks() {
  // Not needed for this setup
}

void main() {
  setUpAll(() async {
    setupFirebaseAuthMocks();
  });

  testWidgets('App loads without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('Login screen displays correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('ยินดีต้อนรับสู่ลิขิตฟ้า'), findsOneWidget);
    expect(find.text('อีเมล'), findsOneWidget);
    expect(find.text('รหัสผ่าน'), findsOneWidget);
    expect(find.text('เข้าสู่ระบบ'), findsOneWidget);
    expect(find.text('สมัครสมาชิก'), findsOneWidget); // ✅ แก้ไขเป็น 'สมัครสมาชิก' เพื่อให้ตรงกับ UI
  });
}
