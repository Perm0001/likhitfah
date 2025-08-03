// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // For debugPrint and kIsWeb
import 'package:likhit_fah/screens/login_screen.dart';
import 'package:likhit_fah/game/my_game.dart';
import 'package:flame/game.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Global variables provided by the Canvas environment - ยังคงมีอยู่แต่จะไม่ใช้สำหรับ Firebase
const String __app_id = String.fromEnvironment('APP_ID', defaultValue: 'default-app-id');
const String __firebase_config = String.fromEnvironment('FIREBASE_CONFIG', defaultValue: '{}');
const String __initial_auth_token = String.fromEnvironment('INITIAL_AUTH_token', defaultValue: '');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => MyAppState();
}

class MyAppState extends State<MyApp> {
  bool _isLoggedIn = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    debugPrint('MyAppState: initState called. Starting _checkLoginStatus.');
    // ยังคงเรียก _checkLoginStatus เพื่อโหลด token (สำหรับ debug และให้มันอยู่ใน SharedPreferences)
    // แต่เราจะไม่ใช้มันเพื่อล็อกอินอัตโนมัติในทันที
    _checkLoginStatus(); 
  }

  /// ตรวจสอบสถานะการล็อกอินจาก SharedPreferences (JWT Token)
  /// แต่จะไม่ได้ทำให้ _isLoggedIn เป็น true โดยอัตโนมัติ
  Future<void> _checkLoginStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      debugPrint('MyAppState: Token retrieved from SharedPreferences during startup: ${token != null && token.isNotEmpty ? "Found" : "Not Found"}');

      // --- การเปลี่ยนแปลงสำคัญตรงนี้ ---
      // เราจะไม่ตั้งค่า _isLoggedIn ให้เป็น true อัตโนมัติที่นี่อีกต่อไป
      // ไม่ว่าจะมี token อยู่หรือไม่ก็ตาม แอปจะแสดงหน้า Login เสมอเมื่อเริ่มต้น/รีเฟรช
      _isLoggedIn = false; // บังคับให้สถานะเริ่มต้นเป็น logged out เสมอ
      debugPrint('MyAppState: _isLoggedIn forced to false on startup for Login Screen display.');

    } catch (e) {
      debugPrint('❌ MyAppState: Error checking login status (not critical for initial display): $e');
      _isLoggedIn = false; // ให้แน่ใจว่าเป็น false ในกรณีที่มีข้อผิดพลาดด้วย
    } finally {
      setState(() {
        _isLoading = false;
        debugPrint('MyAppState: _isLoading set to false. UI will now render based on _isLoggedIn (which is currently false).');
      });
    }
  }

  /// ใช้สำหรับเปลี่ยนสถานะการล็อกอินจากหน้าอื่น (เช่น LoginScreen)
  void setLoggedIn(bool value) {
    setState(() {
      _isLoggedIn = value;
      debugPrint('MyAppState: setLoggedIn called. _isLoggedIn set to $value.');
    });
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('MyAppState: build method called. _isLoading: $_isLoading, _isLoggedIn: $_isLoggedIn');
    if (_isLoading) {
      debugPrint('MyAppState: Currently loading, showing CircularProgressIndicator.');
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    // ตอนนี้ _isLoggedIn จะเป็น true ได้ก็ต่อเมื่อ setLoggedIn(true) ถูกเรียก
    // หลังจากกดปุ่ม "เข้าสู่โลกแห่งเกม" บน LoginScreen สำเร็จเท่านั้น
    if (_isLoggedIn) {
      debugPrint('MyAppState: User is logged in, showing GameWidget.');
    } else {
      debugPrint('MyAppState: User is not logged in, showing LoginScreen.');
    }

    return MaterialApp(
      title: 'ลิขิตฟ้า',
      theme: ThemeData(
        primarySwatch: Colors.deepOrange,
        fontFamily: 'Kanit',
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: _isLoggedIn ? GameWidget(game: MyGame()) : LoginScreen(
        onLoginSuccess: () {
          // นี่คือ Callback ที่ถูกเรียกเมื่อ LoginScreen ล็อกอินสำเร็จ
          debugPrint('MyAppState: Login success callback received from LoginScreen. Setting _isLoggedIn to true.');
          setLoggedIn(true); // เปลี่ยนสถานะเป็นล็อกอินแล้ว เพื่อเด้งเข้าหน้าเกม
        },
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
