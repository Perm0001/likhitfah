// lib/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:flame/game.dart' hide Route; // ซ่อน Route ของ Flame เพื่อหลีกเลี่ยง conflict
import 'package:video_player/video_player.dart';
import 'package:flutter/foundation.dart'; // For debugPrint and kIsWeb
import 'package:shared_preferences/shared_preferences.dart'; // สำหรับ logout

import '../game/my_game.dart';
import '../services/api_service.dart';
import '../main.dart'; // Import main.dart เพื่อเข้าถึง MyAppState

// Global variables provided by the Canvas environment (ยังคงมีอยู่แต่ไม่ใช้สำหรับ Firebase)
const String __app_id = String.fromEnvironment('APP_ID', defaultValue: 'default-app-id');
const String __firebase_config = String.fromEnvironment('FIREBASE_CONFIG', defaultValue: '{}');
const String __initial_auth_token = String.fromEnvironment('INITIAL_AUTH_TOKEN', defaultValue: '');

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;
  const LoginScreen({super.key, this.onLoginSuccess});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController(); // ยังคงมีไว้สำหรับโหมดสมัครสมาชิก
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _isControllerInitialized = false;
  bool _isRegistering = false;
  bool _isLoading = false;
  String? _videoErrorMessage;
  bool _userInteracted = false;
  bool _useGradientBackground = true;
  bool _videoWithSound = true; // ยังคงเก็บตัวแตรนี้ไว้เพื่อควบคุมเสียง

  final ApiService _apiService = ApiService();

  String? _userId; // เก็บ User ID (แม้ว่าจะไม่แสดงใน UI แล้ว)

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeVideoPlayer();
    _loadUserDataFromPrefs(); // โหลด User ID, Email, Username ที่เคยบันทึกไว้
  }

  /// โหลด User ID, Email, Username จาก SharedPreferences เพื่อแสดงใน UI (แต่ตอนนี้ User ID จะไม่แสดงแล้ว)
  Future<void> _loadUserDataFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final storedUserId = prefs.getString('user_id');
    final storedEmail = prefs.getString('email');
    final storedUsername = prefs.getString('username');

    if (mounted) {
      setState(() {
        _userId = storedUserId;
        _emailController.text = storedEmail ?? '';
        _usernameController.text = storedUsername ?? '';
      });
    }
  }

  /// Initializes the background video player from assets or network fallbacks.
  void _initializeVideoPlayer() async {
    try {
      debugPrint('🎥 กำลังเริ่มต้นวิดีโอ player จาก assets...');
      
      _controller = VideoPlayerController.asset(
        'assets/videos/background_login.mp4',
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: false, 
          allowBackgroundPlayback: false,
        ),
      );

      await _controller!.initialize().timeout(
        const Duration(seconds: 15), 
        onTimeout: () {
          throw Exception('Video assets initialization timeout after 15 seconds');
        },
      );

      if (!mounted) return;
      
      setState(() {
        _isControllerInitialized = true;
        _videoErrorMessage = null;
        _useGradientBackground = false; 
      });
      
      _controller!.setLooping(true);
      _controller!.setVolume(0.0); // เริ่มต้นแบบไม่มีเสียงเพื่อหลีกเลี่ยง autoplay block
      
      if (kIsWeb) {
        _tryPlayVideo(); // พยายามเล่นวิดีโอสำหรับเว็บ
      } else {
        // สำหรับ Non-web, จะยังไม่เล่นทันที ให้รอ user interaction
        // _controller!.play(); 
        // _controller!.setVolume(0.3); 
      }
      debugPrint('✅ วิดีโอ assets ทำงานสำเร็จ');
      
    } catch (error) {
      debugPrint("❌ Error initializing video from assets: $error");
      // ถ้าโหลดจาก assets ไม่ได้ ให้ลองจาก network URL
      _initializeNetworkVideoPlayer(); 
    }
  }

  /// Initializes a network video player if the asset one fails
  void _initializeNetworkVideoPlayer() async {
    try {
      debugPrint('🔄 กำลังลองวิดีโอจาก network fallback...');
      _controller?.dispose(); // ปิด controller เดิมก่อน
      
      _controller = VideoPlayerController.networkUrl(
        Uri.parse('https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4'), // URL หลัก
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: false,
          allowBackgroundPlayback: false,
        ),
      );
      
      await _controller!.initialize().timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Network video initialization timeout');
        },
      );
      
      if (!mounted) return;
      
      setState(() {
        _isControllerInitialized = true;
        _videoErrorMessage = null;
        _useGradientBackground = false;
      });
      
      await _controller!.setLooping(true);
      await _controller!.setVolume(0.0); // เริ่มต้นแบบไม่มีเสียง
      
      if (kIsWeb) {
        _tryPlayVideo(); // พยายามเล่นวิดีโอสำหรับเว็บ
      } else {
        // สำหรับ Non-web, จะยังไม่เล่นทันที ให้รอ user interaction
        // _controller!.play();
        // _controller!.setVolume(0.3);
      }
      debugPrint('✅ วิดีโอ network ทำงานสำเร็จ');
      
    } catch (networkError) {
      debugPrint("❌ วิดีโอ network ก็ล้มเหลว: $networkError");
      // ถ้า network video ก็ล้มเหลว ให้ลอง fallback อีกอัน
      _initializeAnotherNetworkVideoPlayer();
    }
  }

  /// Initializes yet another network video player if the first network one fails
  void _initializeAnotherNetworkVideoPlayer() async {
    try {
      debugPrint('🔄 กำลังลองวิดีโอจาก network fallback ตัวที่สอง...');
      _controller?.dispose(); 
      
      _controller = VideoPlayerController.networkUrl(
        Uri.parse('https://sample-videos.com/zip/10/mp4/SampleVideo_1280x720_2mb.mp4'), // URL สำรอง
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: false,
          allowBackgroundPlayback: false,
        ),
      );
      
      await _controller!.initialize().timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Fallback network video initialization timeout');
        },
      );
      
      if (!mounted) return;
      
      setState(() {
        _isControllerInitialized = true;
        _videoErrorMessage = null;
        _useGradientBackground = false;
      });
      
      await _controller!.setLooping(true);
      await _controller!.setVolume(0.0); // เริ่มต้นแบบไม่มีเสียง
      
      if (kIsWeb) {
        _tryPlayVideo(); // พยายามเล่นวิดีโอสำหรับเว็บ
      } else {
        // สำหรับ Non-web, จะยังไม่เล่นทันที ให้รอ user interaction
        // _controller!.play();
        // _controller!.setVolume(0.3);
      }
      debugPrint('✅ วิดีโอ network fallback ตัวที่สอง ทำงานสำเร็จ');
      
    } catch (finalError) {
      debugPrint("❌ ไม่สามารถโหลดวิดีโอใดๆ ได้เลย: $finalError");
      if (mounted) {
        setState(() {
          _isControllerInitialized = false;
          _videoErrorMessage = "ไม่สามารถโหลดวิดีโอพื้นหลังได้"; // ข้อความสั้นลง
          _useGradientBackground = true; // กลับไปใช้ gradient
        });
      }
    }
  }

  /// Handles user interaction to play video and enable sound
  void _handleUserInteraction() {
    if (_controller == null || !_isControllerInitialized) return;

    if (!_controller!.value.isPlaying) {
      _controller!.play().then((_) {
        debugPrint('🎬 Video started playing after user interaction');
        // เมื่อวิดีโอเริ่มเล่น ให้ตั้งค่าเสียงทันที
        _controller!.setVolume(0.3);
        debugPrint('🔊 Video sound enabled after user interaction');
        if (mounted) {
          setState(() {
            _userInteracted = true; // Mark as interacted
            _videoErrorMessage = null; // Clear error message related to autoplay
          });
        }
      }).catchError((e) {
        debugPrint('❌ Failed to play video after user interaction: $e');
        if(mounted) {
          setState(() {
            _videoErrorMessage = "ไม่สามารถเล่นวิดีโอหลังจากคลิก: $e";
          });
        }
      });
    } else if (_controller!.value.volume == 0.0) { 
      // ถ้าวิดีโอกำลังเล่นแต่ไม่มีเสียง
      _controller!.setVolume(0.3);
      debugPrint('🔊 Video sound enabled after user interaction');
      if (mounted) {
        setState(() {
          _videoErrorMessage = null;
        });
      }
    }
  }

  /// Attempts to play video for web (handling autoplay policies)
  void _tryPlayVideo() async {
    if (_controller == null || !_isControllerInitialized) return;
    try {
      await _controller!.play();
      debugPrint('🎬 Video started playing automatically (web)');
      // If video played, set user interacted true to allow sound on next interaction
      setState(() {
        _userInteracted = true;
      });
      // สำหรับเว็บ จะตั้งค่าเสียงเป็น 0.3 ทันทีที่เล่นได้ (อาจจะไม่มีผลถ้า autoplay block)
      _controller!.setVolume(0.3); 
    } catch (e) {
      debugPrint('⚠️ Autoplay blocked or failed, waiting for user interaction: $e');
      if (mounted) {
        setState(() {
          _userInteracted = false; // Reset if autoplay fails, so click still works
          _videoErrorMessage = "แตะหน้าจอเพื่อเล่นวิดีโอพร้อมเสียง"; // ข้อความแจ้งเตือน
        });
      }
    }
  }

  // ไม่ใช้แล้วเพราะไม่มีปุ่มเสียง
  void _toggleVideoSound() {
    // ไม่มีโค้ด
  }

  // ฟังก์ชันสำหรับเข้าสู่ระบบผู้ใช้
  Future<void> _loginUser() async {
    if (_usernameController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
      _showSnackBar('กรุณากรอกชื่อผู้ใช้และรหัสผ่านก่อนเข้าสู่ระบบ'); 
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await _apiService.loginUser(
        _usernameController.text.trim(), 
        _passwordController.text.trim(),
      );

      if (response['success']) {
        _showSnackBar(response['message']);
        if (mounted) {
          final prefs = await SharedPreferences.getInstance();
          setState(() {
            _userId = prefs.getString('user_id'); 
          });
          // เรียก callback ที่ส่งมาจาก MyApp เพื่อแจ้งว่า Login สำเร็จ
          // ซึ่งจะทำให้ MyAppState เปลี่ยนสถานะ _isLoggedIn และนำไปสู่หน้า GameWidget
          debugPrint('LoginScreen: Calling onLoginSuccess callback.');
          widget.onLoginSuccess?.call(); 
        }
      } else {
        String displayMessage = response['message'];
        if (response.containsKey('message') && (response['message'].contains('Unauthorized') || 
            response['message'].contains('Invalid credentials') ||
            response['message'].contains('ไม่ถูกต้อง'))) { 
          displayMessage = 'ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง';
        }
        _showSnackBar(displayMessage);
      }
    } catch (e) {
      debugPrint('Login Error: $e');
      _showSnackBar('เกิดข้อผิดพลาด: ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ได้');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // ฟังก์ชันสำหรับลงทะเบียนผู้ใช้
  Future<void> _registerUser() async {
    if (_passwordController.text.trim() != _confirmPasswordController.text.trim()) {
      _showSnackBar('รหัสผ่านไม่ตรงกัน');
      return;
    }
    if (_usernameController.text.isEmpty) {
      _showSnackBar('กรุณากรอกชื่อผู้ใช้');
      return;
    }
    if (_emailController.text.isEmpty) {
      _showSnackBar('กรุณากรอกอีเมล');
      return;
    }
    if (_passwordController.text.length < 6) {
      _showSnackBar('รหัสผ่านต้องมีความยาวอย่างน้อย 6 ตัวอักษร');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await _apiService.registerUser(
        _usernameController.text.trim(),
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      if (response['success']) {
        _showSnackBar(response['message']);
        setState(() {
          _isRegistering = false; // กลับไปโหมด Login
          _passwordController.clear();
          _confirmPasswordController.clear();
          // ✅ ลบ widget.onLoginSuccess?.call(); ออกจากตรงนี้
          // เพื่อให้หลังจากสมัครสำเร็จ กลับมาหน้า Login แทนที่จะเข้าเกมทันที
        });
      } else {
        String displayMessage = response['message'];
        if (response.containsKey('message') && (response['message'].contains('already exists') || 
            response['message'].contains('duplicate entry') ||
            response['message'].contains('ซ้ำ') || 
            displayMessage.contains('ใช้ไปแล้ว'))) { 
          displayMessage = 'ชื่อผู้ใช้กับอีเมลนี้ได้ใช้ไปแล้ว';
        }
        _showSnackBar(displayMessage);
      }
    } catch (e) {
      debugPrint('Register Error: $e');
      _showSnackBar('เกิดข้อผิดพลาด: ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ได้');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// แสดง SnackBar สำหรับข้อความแจ้งเตือน
  void _showSnackBar(String message) {
    if (!mounted) return; 
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 4),
        backgroundColor: message.contains('✅') ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (_controller == null || !_isControllerInitialized) return;

    if (state == AppLifecycleState.paused) {
      _controller!.pause();
      debugPrint('⏸️ วิดีโอหยุดชั่วคราว (App Paused)');
    } else if (state == AppLifecycleState.resumed) {
      if (!_controller!.value.isPlaying && _userInteracted) { 
        _controller!.play();
        _controller!.setVolume(0.3); 
        debugPrint('▶️ วิดีโอเล่นต่อพร้อมเสียง (App Resumed)');
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _controller?.dispose(); 
    super.dispose();
  }

  /// สร้าง Widget พื้นหลัง (วิดีโอหรือ Gradient)
  Widget _buildBackground() {
    if (_useGradientBackground || _controller == null || !_isControllerInitialized) {
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(seconds: 20),
        builder: (context, value, child) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(const Color(0xFF1A237E), const Color(0xFF3F51B5), value)!,
                  Color.lerp(const Color(0xFF3F51B5), const Color(0xFF673AB7), value)!,
                  Color.lerp(const Color(0xFF673AB7), const Color(0xFF9C27B0), value)!,
                  Color.lerp(const Color(0xFF9C27B0), const Color(0xFFE91E63), value)!,
                  Color.lerp(const Color(0xFFE91E63), const Color(0xFFFF5722), value)!,
                ],
                stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.5,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.2),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: _controller!.value.size.width,
              height: _controller!.value.size.height,
              child: VideoPlayer(_controller!),
            ),
          ),
        ),
        if (!_controller!.value.isPlaying && _videoErrorMessage == null)
          Positioned.fill(
            child: Container(
              color: Colors.black26, 
              child: Center(
                child: GestureDetector(
                  onTap: _handleUserInteraction, 
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: const Icon(
                      Icons.play_arrow, 
                      color: Colors.white,
                      size: 50,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onTap: _handleUserInteraction, 
        child: Stack(
          children: <Widget>[
            _buildBackground(),
            
            Container(
              color: Colors.black.withOpacity(0.4),
              alignment: Alignment.center,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      'ยินดีต้อนรับสู่ลิขิตฟ้า',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        shadows: const [
                          Shadow(
                            blurRadius: 10.0,
                            color: Colors.black,
                            offset: Offset(3.0, 3.0),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 40),

                    // Toggle buttons for Login/Register mode
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isRegistering = false;
                              _passwordController.clear();
                              _confirmPasswordController.clear();
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: !_isRegistering ? Colors.deepOrange.shade700 : Colors.grey.shade700,
                            foregroundColor: Colors.white,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.horizontal(
                                left: Radius.circular(15.0),
                              ),
                            ),
                          ),
                          child: const Text('เข้าสู่ระบบ'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isRegistering = true;
                              _passwordController.clear();
                              _confirmPasswordController.clear();
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isRegistering ? Colors.deepOrange.shade700 : Colors.grey.shade700,
                            foregroundColor: Colors.white,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.horizontal(
                                right: Radius.circular(15.0),
                              ),
                            ),
                          ),
                          child: const Text('สมัครสมาชิก'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Username field (ใช้ทั้ง Login และ Register)
                    TextField(
                      controller: _usernameController,
                      keyboardType: TextInputType.text, 
                      decoration: InputDecoration(
                        labelText: 'ชื่อผู้ใช้', 
                        hintText: 'กรอกชื่อผู้ใช้ของคุณที่นี่', 
                        filled: true,
                        fillColor: Colors.black.withOpacity(0.7),
                        labelStyle: const TextStyle(color: Colors.white70),
                        hintStyle: const TextStyle(color: Colors.white54),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15.0),
                          borderSide: BorderSide.none,
                        ),
                        prefixIcon: const Icon(Icons.person, color: Colors.white70), 
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 20),

                    // Email field (แสดงเฉพาะการลงทะเบียน)
                    if (_isRegistering)
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: 'อีเมล',
                          hintText: 'กรอกอีเมลของคุณที่นี่',
                          filled: true,
                          fillColor: Colors.black.withOpacity(0.7),
                          labelStyle: const TextStyle(color: Colors.white70),
                          hintStyle: const TextStyle(color: Colors.white54),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15.0),
                            borderSide: BorderSide.none,
                          ),
                          prefixIcon: const Icon(Icons.email, color: Colors.white70),
                        ),
                        style: const TextStyle(color: Colors.white),
                      ),
                    if (_isRegistering) const SizedBox(height: 20),

                    // Password field
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'รหัสผ่าน',
                        hintText: 'กรอกรหัสผ่านของคุณ',
                        filled: true,
                        fillColor: Colors.black.withOpacity(0.7),
                        labelStyle: const TextStyle(color: Colors.white70),
                        hintStyle: const TextStyle(color: Colors.white54),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15.0),
                          borderSide: BorderSide.none,
                        ),
                        prefixIcon: const Icon(Icons.lock, color: Colors.white70),
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 20),

                    // Confirm password field (เฉพาะการลงทะเบียน)
                    if (_isRegistering)
                      TextField(
                        controller: _confirmPasswordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'ยืนยันรหัสผ่าน',
                          hintText: 'กรอกรหัสผ่านอีกครั้ง',
                          filled: true,
                          fillColor: Colors.black.withOpacity(0.7),
                          labelStyle: const TextStyle(color: Colors.white70),
                          hintStyle: const TextStyle(color: Colors.white54),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15.0),
                            borderSide: BorderSide.none,
                          ),
                          prefixIcon: const Icon(Icons.lock_open, color: Colors.white70),
                        ),
                        style: const TextStyle(color: Colors.white),
                      ),
                    if (_isRegistering) const SizedBox(height: 20),

                    _isLoading
                        ? const CircularProgressIndicator(color: Colors.deepOrange)
                        : Column(
                            children: [
                              ElevatedButton(
                                onPressed: _isRegistering ? _registerUser : _loginUser,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.deepOrange.shade700,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15.0),
                                  ),
                                ),
                                child: Text(
                                  _isRegistering ? 'สมัครสมาชิก' : 'เข้าสู่โลกแห่งเกม',
                                  style: const TextStyle(fontSize: 20),
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Logout Button
                              if (_userId != null && _userId!.isNotEmpty)
                                TextButton(
                                  onPressed: () async {
                                    await _apiService.logout();
                                    if (mounted) {
                                      setState(() {
                                        _userId = null;
                                        _emailController.clear();
                                        _usernameController.clear();
                                        _passwordController.clear();
                                        _confirmPasswordController.clear();
                                      });
                                      WidgetsBinding.instance.addPostFrameCallback((_) {
                                        final myAppState = context.findAncestorStateOfType<MyAppState>();
                                        myAppState?.setLoggedIn(false);
                                      });
                                    }
                                    _showSnackBar('✅ ออกจากระบบแล้ว');
                                  },
                                  child: const Text(
                                    'ออกจากระบบ',
                                    style: TextStyle(color: Colors.white70, fontSize: 16),
                                  ),
                                ),
                            ],
                          ),
                    const SizedBox(height: 20),

                    // ข้อความแจ้งเตือนวิดีโอ (ถ้ามี)
                    if (_videoErrorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(8.0),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade900.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _videoErrorMessage!,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.yellow,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
