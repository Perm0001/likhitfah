// lib/game/shimmering_particles_component.dart
import 'dart:math'; // For Random
import 'package:flame/components.dart';
// ไม่จำเป็นต้อง import 'package:flame/game.dart'; ใน Component โดยตรงอีกต่อไป
import 'package:flutter/material.dart'; // For Color and Paint

// Component สำหรับสร้างเอฟเฟกต์ประกายแสงระยิบระยับ
class ShimmeringParticlesComponent extends Component {
  final Random _random = Random();
  final List<Particle> _particles = []; // เก็บรายการอนุภาค
  final int _maxParticles = 80; // จำนวนอนุภาคสูงสุด
  final double _particleSize = 1.5; // ขนาดของแต่ละอนุภาค
  // กำหนดพื้นที่ที่อนุภาคจะเกิด (เช่น ครึ่งบนของหน้าจอ)
  final double _spawnAreaWidthMultiplier = 1.0; // เกิดทั่วความกว้าง
  final double _spawnAreaHeightMultiplier = 0.6; // เกิดใน 60% แรกของความสูง

  // รับขนาดเกมมาใน constructor โดยตรง
  Vector2 _gameSize; // ✅ เปลี่ยนมาใช้ตัวแปรนี้เพื่อเก็บขนาดเกม

  // Constructor รับขนาดเกมมา
  ShimmeringParticlesComponent({required Vector2 gameSize}) : _gameSize = gameSize;

  @override
  void onGameResize(Vector2 gameSize) {
    super.onGameResize(gameSize);
    _gameSize = gameSize; // อัปเดตขนาดเกมเมื่อมีการปรับขนาดหน้าจอ
    // ล้างอนุภาคเมื่อขนาดเกมเปลี่ยน เพื่อสร้างใหม่ให้เข้ากับขนาดใหม่
    _particles.clear();
  }

  @override
  void update(double dt) {
    super.update(dt);

    // เพิ่มอนุภาคใหม่ถ้าจำนวนยังไม่ถึงสูงสุด
    if (_particles.length < _maxParticles) {
      // คำนวณตำแหน่งเกิดอนุภาคแบบสุ่มในพื้นที่ที่กำหนด โดยใช้ _gameSize
      final spawnX = _gameSize.x * (0.5 - _spawnAreaWidthMultiplier / 2) + _random.nextDouble() * _gameSize.x * _spawnAreaWidthMultiplier;
      final spawnY = _gameSize.y * (0.1) + _random.nextDouble() * _gameSize.y * _spawnAreaHeightMultiplier; // เกิดสูงขึ้นมาหน่อย
      
      _particles.add(Particle(
        position: Vector2(spawnX, spawnY),
        color: Colors.white.withOpacity(0.0), // เริ่มต้นใส
        lifespan: 0.8 + _random.nextDouble() * 1.5, // อายุของอนุภาคในหน่วยวินาที (0.8 - 2.3 วินาที)
        velocity: Vector2(_random.nextDouble() * 10 - 5, _random.nextDouble() * 10 - 5), // การเคลื่อนที่แบบสุ่มเล็กน้อย
      ));
    }

    // อัปเดตตำแหน่งและสถานะของอนุภาค และลบอนุภาคที่หมดอายุ
    _particles.removeWhere((p) {
      p.lifespan -= dt; // ลดอายุ
      p.position.add(p.velocity * dt); // อัปเดตตำแหน่ง
      
      // คำนวณความโปร่งแสงเพื่อสร้างเอฟเฟกต์เฟดเข้าและออก
      final opacityProgress = 1.0 - (p.lifespan / p._initialLifespan); // ความคืบหน้าของอายุ (0 -> 1)
      if (opacityProgress < 0.5) { // เฟดเข้าในช่วงครึ่งแรกของอายุ
        p.color = p.color.withOpacity(opacityProgress * 2 * 0.6); // ความโปร่งแสงสูงสุด 0.6
      } else { // เฟดออกในช่วงครึ่งหลังของอายุ
        p.color = p.color.withOpacity((1.0 - opacityProgress) * 2 * 0.6);
      }
      return p.lifespan <= 0; // ลบอนุภาคที่หมดอายุ
    });
  }

  @override
  void render(Canvas canvas) {
    // วาดแต่ละอนุภาคบน Canvas
    for (var p in _particles) {
      canvas.drawCircle(p.position.toOffset(), _particleSize, Paint()..color = p.color);
    }
  }
}

// คลาสสำหรับข้อมูลของอนุภาคแต่ละตัว
class Particle {
  Vector2 position;
  Color color;
  double lifespan;
  Vector2 velocity;
  final double _initialLifespan; // เก็บอายุเริ่มต้นไว้สำหรับคำนวณความโปร่งแสง

  Particle({required this.position, required this.color, required this.lifespan, required this.velocity})
      : _initialLifespan = lifespan;
}
