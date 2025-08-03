// lib/services/api_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart'; // For debugPrint

class ApiService {
  final String _baseUrl = 'http://localhost:3000'; 

  // สำหรับการลงทะเบียนผู้ใช้
  Future<Map<String, dynamic>> registerUser(String username, String email, String password) async {
    final url = Uri.parse('$_baseUrl/register');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'username': username,
          'email': email,
          'password': password,
        }),
      );

      final responseBody = json.decode(response.body);
      debugPrint('Register Response Status: ${response.statusCode}');
      debugPrint('Register Response Body: $responseBody');

      if (response.statusCode == 201) { // 201 Created
        return {'success': true, 'message': responseBody['message']};
      } else {
        return {'success': false, 'message': responseBody['message'] ?? 'เกิดข้อผิดพลาดในการลงทะเบียน'};
      }
    } catch (e) {
      debugPrint('❌ Register API Call Error: $e');
      return {'success': false, 'message': 'ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ได้: $e'};
    }
  }

  // สำหรับการเข้าสู่ระบบผู้ใช้
  Future<Map<String, dynamic>> loginUser(String username, String password) async { 
    final url = Uri.parse('$_baseUrl/login');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'username': username, 
          'password': password,
        }),
      );

      final responseBody = json.decode(response.body);
      debugPrint('Login Response Status: ${response.statusCode}');
      debugPrint('Login Response Body: $responseBody');

      if (response.statusCode == 200) { 
        final token = responseBody['token'];
        final user = responseBody['user'];
        // เก็บ Token และข้อมูลผู้ใช้ไว้ใน Shared Preferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('jwt_token', token);
        await prefs.setString('user_id', user['id'].toString());
        await prefs.setString('username', user['username']);
        await prefs.setString('email', user['email']);
        debugPrint('✅ ApiService: Token and user data saved to SharedPreferences.'); 

        return {'success': true, 'message': responseBody['message'], 'token': token, 'user': user};
      } else {
        // ในกรณีที่ login ไม่สำเร็จ ให้ส่ง success: false และ message กลับไป
        return {'success': false, 'message': responseBody['message'] ?? 'ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง'}; 
      }
    } catch (e) {
      debugPrint('❌ Login API Call Error: $e');
      return {'success': false, 'message': 'ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ได้: $e'};
    }
  }

  // สำหรับ Logout - ลบ Token ออกจาก Shared Preferences
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('user_id');
    await prefs.remove('username');
    await prefs.remove('email');
    debugPrint('🗑️ User logged out and token removed from SharedPreferences.');
  }

  // สำหรับดึง User ID จาก SharedPreferences (ใช้แสดงใน UI)
  Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_id');
  }
}
