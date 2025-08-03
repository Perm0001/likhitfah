// lib/game/basic_enemy_component.dart
import 'package:flame/components.dart';
import 'package:flutter/material.dart'; // สำหรับ Colors, Paint

// คลาสสำหรับศัตรู/อุปสรรคแบบง่ายๆ ในเกม
class BasicEnemyComponent extends RectangleComponent with HasGameRef {
  // สุขภาพของศัตรู
  int health;
  final int maxHealth;
  
  // สำหรับการเปลี่ยนสีเมื่อถูกโจมตี
  final Paint _originalPaint = Paint()..color = Colors.red.withOpacity(0.8);
  final Paint _hitPaint = Paint()..color = Colors.orange.withOpacity(0.9);
  
  double _hitEffectDuration = 0.0;
  final double _maxHitEffectDuration = 0.1; // ระยะเวลาที่แสดงผลโดนโจมตี

  BasicEnemyComponent({
    required Vector2 position,
    required Vector2 size,
    this.maxHealth = 10,
  }) : health = maxHealth,
       super(
          position: position,
          size: size,
          paint: Paint()..color = Colors.red.withOpacity(0.8), // สีเริ่มต้น
          anchor: Anchor.center,
       );

  @override
  void onLoad() {
    // สามารถโหลด Sprite แทน RectangleComponent ได้ในอนาคต
    // sprite = await gameRef.loadSprite('enemy_sprite.png');
  }

  @override
  void update(double dt) {
    super.update(dt);

    // จัดการเอฟเฟกต์การโดนโจมตี
    if (_hitEffectDuration > 0) {
      _hitEffectDuration -= dt;
      if (_hitEffectDuration <= 0) {
        paint = _originalPaint; // กลับเป็นสีปกติ
      }
    }

    // สามารถเพิ่ม logic การเคลื่อนที่ของศัตรู หรือ AI ที่นี่ได้
  }

  // เมธอดเมื่อศัตรูถูกโจมตี
  void takeDamage(int amount) {
    health -= amount;
    paint = _hitPaint; // เปลี่ยนสีเป็นสีโดนโจมตี
    _hitEffectDuration = _maxHitEffectDuration; // เริ่มนับเวลาเอฟเฟกต์
    debugPrint('Enemy took $amount damage. Health: $health');

    if (health <= 0) {
      removeFromParent(); // ลบศัตรูออกจากเกมเมื่อเลือดหมด
      debugPrint('Enemy defeated!');
      // สามารถเพิ่ม logic การได้รับไอเทม, คะแนน หรือการสิ้นสุดการต่อสู้ที่นี่ได้
    }
  }
}
