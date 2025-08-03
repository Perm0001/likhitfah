// lib/game/dialog_box_component.dart
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

// คลาสสำหรับกล่องบทสนทนาตัวละคร
class DialogBoxComponent extends Component {
  final String characterName;
  final String message;
  final Vector2 gameSize; // เก็บขนาดของเกมไว้
  final Duration duration;

  RectangleComponent? _dialogBackground;
  RectangleComponent? _dialogBorder;
  TextComponent? _nameText; // ใช้ TextComponent สำหรับชื่อตัวละคร
  TextComponent? _dialogText; // ใช้ TextComponent สำหรับข้อความบทสนสนทนา

  DialogBoxComponent({
    required this.characterName,
    required this.message,
    required this.gameSize,
    this.duration = const Duration(seconds: 3),
  });

  @override
  Future<void> onLoad() async {
    // สร้างพื้นหลังสำหรับกล่องบทสนทนา
    _dialogBackground = RectangleComponent(
      size: Vector2(gameSize.x * 0.85, gameSize.y * 0.25),
      position: Vector2(gameSize.x * 0.075, gameSize.y * 0.7),
      paint: Paint()
        ..color = Colors.blue.shade800.withOpacity(0.95),
    );

    // กรอบทอง
    _dialogBorder = RectangleComponent(
      size: Vector2(gameSize.x * 0.85, gameSize.y * 0.25),
      position: Vector2(gameSize.x * 0.075, gameSize.y * 0.7),
      paint: Paint()
        ..color = Colors.amber.shade700
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // ชื่อตัวละคร
    _nameText = TextComponent(
      text: '💬 $characterName',
      position: Vector2(gameSize.x * 0.1, gameSize.y * 0.72),
      textRenderer: TextPaint(
        style: const TextStyle(
          fontSize: 16,
          color: Colors.amber,
          fontWeight: FontWeight.bold,
          fontFamily: 'Kanit', // ใช้ Kanit สำหรับชื่อตัวละคร
        ),
      ),
    );

    // ข้อความบทสนทนา
    _dialogText = TextComponent(
      text: message,
      position: Vector2(gameSize.x * 0.1, gameSize.y * 0.76),
      textRenderer: TextPaint( // ใช้ TextPaint ปกติ
        style: const TextStyle(
          fontSize: 14,
          color: Colors.white,
          fontFamily: 'Kanit', // ใช้ Kanit สำหรับบทสนทนา
          height: 1.3,
        ),
      ),
      // กำหนดขนาดของ Component เพื่อให้ข้อความ Wrap อัตโนมัติ (Flame 1.29.0)
      size: Vector2(gameSize.x * 0.75, gameSize.y * 0.15), // กำหนดขนาดที่ข้อความจะถูก render ภายใน
    );

    // เพิ่ม Components เข้าสู่เกม
    add(_dialogBackground!);
    add(_dialogBorder!);
    add(_nameText!);
    add(_dialogText!);

    // กำหนดให้ลบตัวเองออกหลังจากระยะเวลาที่กำหนด
    Future.delayed(duration, () {
      if (isMounted) {
        removeFromParent();
      }
    });
  }

  @override
  void onGameResize(Vector2 gameSize) {
    super.onGameResize(gameSize);

    // ปรับขนาดและตำแหน่งของ DialogBoxComponent เมื่อจอเปลี่ยน
    if (_dialogBackground != null) {
      _dialogBackground!.size = Vector2(gameSize.x * 0.85, gameSize.y * 0.25);
      _dialogBackground!.position = Vector2(gameSize.x * 0.075, gameSize.y * 0.7);
    }
    if (_dialogBorder != null) {
      _dialogBorder!.size = Vector2(gameSize.x * 0.85, gameSize.y * 0.25);
      _dialogBorder!.position = Vector2(gameSize.x * 0.075, gameSize.y * 0.7);
    }
    if (_nameText != null) {
      _nameText!.position = Vector2(gameSize.x * 0.1, gameSize.y * 0.72);
    }
    if (_dialogText != null) {
      _dialogText!.position = Vector2(gameSize.x * 0.1, gameSize.y * 0.76);
      // ปรับขนาดของ _dialogText component เพื่อให้ข้อความ wrap ได้ถูกต้อง
      _dialogText!.size = Vector2(gameSize.x * 0.75, gameSize.y * 0.15);
    }
  }
}