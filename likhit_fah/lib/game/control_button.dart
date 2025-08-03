// lib/game/control_button.dart
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';

// คลาสสำหรับสร้างปุ่มควบคุมในเกม
class ControlButton extends PositionComponent with TapCallbacks {
  final String label; // ข้อความบนปุ่ม
  final VoidCallback onPressed; // Callback เมื่อกดปุ่ม
  final Vector2 buttonSize;
  final Color backgroundColor;
  final Color textColor;
  final double fontSize;
  final VoidCallback? onRelease; // Callback เมื่อปล่อยนิ้วออกจากปุ่ม

  // สถานะการเปิด/ปิดการใช้งานปุ่ม (จะส่งผลต่อ opacity และการกด)
  bool enabled; // ✅ เพิ่ม enabled property

  // Components ย่อย
  RectangleComponent? _backgroundRect; // ใช้ RectangleComponent วาดด้วย Paint
  TextComponent? _buttonText;

  // Paint สำหรับการควบคุม opacity ของปุ่ม
  final Paint _buttonPaint = Paint();
  final Paint _textPaint = Paint();

  // Constructor
  ControlButton({
    required this.label,
    required this.onPressed,
    required Vector2 position,
    Vector2? buttonSize, // รับเป็น nullable เพื่อให้กำหนดค่าเริ่มต้นได้
    this.backgroundColor = Colors.blueGrey,
    this.textColor = Colors.white,
    this.fontSize = 20.0,
    int? priority,
    this.enabled = true, // ✅ กำหนดค่าเริ่มต้น
    this.onRelease, // รับ callback เมื่อปล่อยนิ้ว
  }) : buttonSize = buttonSize ?? Vector2(80, 80), // ✅ ลบ const ตรงนี้ออกแล้ว
       super(
          position: position,
          size: buttonSize ?? Vector2(80, 80), // ใช้ค่าเดียวกันในการกำหนด size ของ super
          anchor: Anchor.center,
          priority: priority ?? 10, // ปุ่มควรอยู่ด้านหน้า
        );

  @override
  Future<void> onLoad() async {
    // กำหนดสีเริ่มต้นให้กับ Paint objects
    _buttonPaint.color = backgroundColor;
    _textPaint.color = textColor;

    // สร้างพื้นหลังปุ่ม (ใช้ RectangleComponent เพื่อให้ง่ายต่อการกำหนดขอบมน)
    _backgroundRect = RectangleComponent(
      size: size, // ใช้ size ของ PositionComponent ซึ่งถูกกำหนดแล้ว
      paint: _buttonPaint, // ใช้ Paint ที่กำหนดไว้
      priority: -1, // พื้นหลังอยู่หลังข้อความ
    );
    add(_backgroundRect!);


    // สร้างข้อความบนปุ่ม
    _buttonText = TextComponent(
      text: label,
      textRenderer: TextPaint(
        style: TextStyle(
          fontSize: fontSize,
          color: _textPaint.color, // ใช้สีจาก _textPaint
          fontWeight: FontWeight.bold,
          fontFamily: 'Kanit', // ใช้ Kanit
        ),
      ),
      anchor: Anchor.center,
      position: size / 2, // วางกึ่งกลางปุ่ม
    );
    add(_buttonText!);

    _updateAppearance(); // อัปเดตการแสดงผลเริ่มต้นตามสถานะ enabled
  }

  // เมธอดสำหรับอัปเดตการแสดงผลตามสถานะ enabled
  void _updateAppearance() {
    if (enabled) {
      _buttonPaint.color = backgroundColor.withOpacity(1.0);
      _textPaint.color = textColor.withOpacity(1.0);
    } else {
      _buttonPaint.color = backgroundColor.withOpacity(0.3); // ทำให้ปุ่มจางลงเมื่อปิดการใช้งาน
      _textPaint.color = textColor.withOpacity(0.3);
    }
    //Force repaint
    _backgroundRect?.paint = _buttonPaint;
    // ไม่ต้องอัปเดต TextRenderer บ่อยๆ เพราะอาจทำให้เกิด performance issue
    // _buttonText?.textRenderer = TextPaint(
    //     style: TextStyle(
    //       fontSize: fontSize,
    //       color: _textPaint.color,
    //       fontWeight: FontWeight.bold,
    //       fontFamily: 'Kanit',
    //     ),
    //   );
  }

  @override
  void render(Canvas canvas) {
    // วาดพื้นหลังปุ่มพร้อมขอบมน
    final RRect rrect = RRect.fromRectAndRadius(size.toRect(), Radius.circular(size.x * 0.2)); // ขอบมน
    canvas.drawRRect(rrect, _buttonPaint); // ใช้ _buttonPaint ที่มีการปรับ opacity แล้ว

    // เรียก render ของ TextComponent
    _buttonText?.render(canvas); // TextComponent จะวาดตัวเอง
  }

  @override
  void update(double dt) {
    super.update(dt);
    _updateAppearance(); // เรียก update appearance ทุกเฟรมเพื่อตอบสนองต่อการเปลี่ยนแปลง enabled
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!enabled) return; // ถ้าปุ่มไม่ enabled ไม่อนุญาตให้กด
    // เอฟเฟกต์เมื่อกด: ปุ่มยุบลงเล็กน้อย
    scale = Vector2.all(0.95); // ยุบ component ทั้งหมด
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (!enabled) return; // ถ้าปุ่มไม่ enabled ไม่อนุญาตให้กด
    // คืนค่าปุ่มและเรียก callback
    scale = Vector2.all(1.0); // คืนค่าขนาด
    onPressed.call();
    onRelease?.call(); // เรียก onRelease callback ด้วย
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    if (!enabled) return; // ถ้าปุ่มไม่ enabled ไม่อนุญาตให้กด
    // คืนค่าปุ่มเมื่อยกเลิกการแตะ
    scale = Vector2.all(1.0); // คืนค่าขนาด
    onRelease?.call(); // เรียก onRelease callback ด้วย
  }

  // อัปเดตขนาดและตำแหน่งเมื่อเกมถูกปรับขนาด
  @override
  void onGameResize(Vector2 gameSize) {
    super.onGameResize(gameSize);
    // ตำแหน่งของปุ่มจะถูกจัดการใน MyGame แล้ว
    // แต่ขนาดของ _backgroundRect และ _buttonText ต้องอัปเดตตาม size ของ ControlButton
    _backgroundRect?.size = size;
    _buttonText?.position = size / 2;
    _buttonText?.textRenderer = TextPaint( // อัปเดต TextRenderer ให้ใช้ fontSize ใหม่เมื่อขนาดเปลี่ยน
      style: TextStyle(
        fontSize: fontSize, // ใช้ fontSize เดิมที่กำหนดไว้
        color: _textPaint.color,
        fontWeight: FontWeight.bold,
        fontFamily: 'Kanit',
      ),
    );
  }
}
