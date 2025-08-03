// lib/game/player_component.dart
import 'package:flame/components.dart';
import 'package:flutter/material.dart'; // สำหรับ Colors, Paint

// คลาสสำหรับตัวละครผู้เล่น (พระเอก)
class PlayerComponent extends SpriteComponent with HasGameRef {
  static const double playerSpeed = 150.0; // ความเร็วการเคลื่อนที่ของพระเอก
  static const double attackDuration = 0.3; // ระยะเวลาของการโจมตี (วินาที)
  static const double powerDuration = 0.5; // ระยะเวลาของการใช้พลัง (วินาที)

  // สถานะการเคลื่อนที่ 4 ทิศทาง
  bool isMovingLeft = false;
  bool isMovingRight = false;
  bool isMovingUp = false; // ✅ เพิ่มสถานะการเคลื่อนที่ขึ้น
  bool isMovingDown = false; // ✅ เพิ่มสถานะการเคลื่อนที่ลง

  bool _isAttackingInternal = false; // สถานะภายในสำหรับควบคุมเอฟเฟกต์
  bool _isUsingPowerInternal = false; // สถานะภายในสำหรับควบคุมเอฟเฟกต์

  double _currentAttackTime = 0.0;
  double _currentPowerTime = 0.0;

  // Getter สำหรับสถานะการโจมตี/ใช้พลังภายนอก (ป้องกันการแก้ไขโดยตรงจากภายนอก)
  bool get isAttacking => _isAttackingInternal;
  bool get isUsingPower => _isUsingPowerInternal;

  PlayerComponent({
    Sprite? sprite,
    Vector2? position,
    Vector2? size,
  }) : super(sprite: sprite, position: position, size: size, anchor: Anchor.center);

  @override
  void update(double dt) {
    super.update(dt);

    // สร้าง Vector การเคลื่อนที่
    final Vector2 displacement = Vector2.zero();
    if (isMovingLeft) {
      displacement.x -= 1;
    }
    if (isMovingRight) {
      displacement.x += 1;
    }
    if (isMovingUp) { // ✅ เพิ่มการเคลื่อนที่ขึ้น
      displacement.y -= 1;
    }
    if (isMovingDown) { // ✅ เพิ่มการเคลื่อนที่ลง
      displacement.y += 1;
    }

    // ทำให้การเคลื่อนที่แนวทแยงมีความเร็วเท่าเดิม
    if (displacement.length2 > 0) {
      position.add(displacement.normalized() * playerSpeed * dt);
    }

    // จำกัดขอบเขตการเคลื่อนที่ให้อยู่ในหน้าจอ
    if (position.x < size.x / 2) {
      position.x = size.x / 2;
    }
    if (position.x > gameRef.size.x - size.x / 2) {
      position.x = gameRef.size.x - size.x / 2;
    }
    if (position.y < size.y / 2) { // ✅ จำกัดขอบเขตด้านบน
      position.y = size.y / 2;
    }
    if (position.y > gameRef.size.y - size.y / 2) { // ✅ จำกัดขอบเขตด้านล่าง
      position.y = gameRef.size.y - size.y / 2;
    }

    // จัดการสถานะการโจมตี
    if (_isAttackingInternal) {
      _currentAttackTime += dt;
      if (_currentAttackTime >= attackDuration) {
        _isAttackingInternal = false;
        _currentAttackTime = 0.0;
        paint.colorFilter = null; // ลบฟิลเตอร์สีออกโดยใช้ paint ของ SpriteComponent
      } else {
        // เอฟเฟกต์สีแดงเมื่อโจมตี
        paint.colorFilter = const ColorFilter.mode(Colors.redAccent, BlendMode.modulate);
      }
    }

    // จัดการสถานะการใช้พลัง
    if (_isUsingPowerInternal) {
      _currentPowerTime += dt;
      if (_currentPowerTime >= powerDuration) {
        _isUsingPowerInternal = false;
        _currentPowerTime = 0.0;
        paint.colorFilter = null; // ลบฟิลเตอร์สีออกโดยใช้ paint ของ SpriteComponent
      } else {
        // เอฟเฟกต์สีฟ้าเรืองแสงเมื่อใช้พลัง
        paint.colorFilter = const ColorFilter.mode(Colors.blueAccent, BlendMode.modulate);
      }
    }
  }

  // ไม่ต้อง Override render เพราะ SpriteComponent มีการ render sprite ให้โดยอัตโนมัติ
  // และจะใช้ `paint` property ที่ถูกกำหนดค่าไว้ใน update() แล้ว

  // เริ่มการโจมตี
  void attack() {
    if (!_isAttackingInternal && !_isUsingPowerInternal) { // ตรวจสอบว่าไม่ได้โจมตีหรือใช้พลังอยู่
      _isAttackingInternal = true;
      _currentAttackTime = 0.0;
      // คุณสามารถเพิ่ม logic การสร้าง Damage หรือ Particle Effect ที่นี่
      debugPrint('Player attacking!');
    }
  }

  // เริ่มใช้พลังภายใน
  void useInternalPower() {
    if (!_isAttackingInternal && !_isUsingPowerInternal) { // ตรวจสอบว่าไม่ได้โจมตีหรือใช้พลังอยู่
      _isUsingPowerInternal = true;
      _currentPowerTime = 0.0;
      // คุณสามารถเพิ่ม logic การสร้าง Skill Effect ที่นี่
      debugPrint('Player using internal power!');
    }
  }

  // รีเซ็ตสถานะการเคลื่อนที่ทั้งหมด
  void stopMoving() {
    isMovingLeft = false;
    isMovingRight = false;
    isMovingUp = false;
    isMovingDown = false;
  }
}
