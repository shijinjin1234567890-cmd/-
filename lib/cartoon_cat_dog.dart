import 'dart:math' as math;
import 'package:flutter/material.dart';

/// 恋爱日记 · 矢量平滑卡通猫狗绘制器
///
/// 用 CustomPainter 程序化绘制，部位完全分离（头 / 身体 / 左右耳 / 尾巴 / 四肢），
/// 每个部位可独立 Transform，从而稳定实现：
///   呼吸浮动、尾巴摆动、耳朵抖动、眨眼、表情切换。
///
/// 相比"生图再抠图"，程序化绘制天然满足开工文档的全部硬性要求：
///   1. 部位分离（可独立控制）
///   2. 线条平滑闭合（贝塞尔曲线，绝不抖线）
///   3. 纯色块、无阴影
///   4. 透明背景、矢量可无限缩放不糊
///   5. 全 App 同一只猫 + 同一只狗（同一份代码，绝不变脸）

// ---------------------------------------------------------------------------
// 调色板（与既有像素版视觉基调一致，但用于平滑矢量）
// ---------------------------------------------------------------------------
class CartoonPalette {
  // 通用描边
  static const Color outline = Color(0xFF5B4A4F);

  // 小猫（女方）：奶油白 + 淡橘斑 + 粉蝴蝶结
  static const Color catFur = Color(0xFFFFF3E4); // 奶油白
  static const Color catPatch = Color(0xFFF7C9A4); // 淡橘斑
  static const Color catBow = Color(0xFFF2A6B4); // 粉蝴蝶结
  static const Color catEarInner = Color(0xFFF7B8C6); // 粉耳内
  static const Color blush = Color(0xFFF8C4CF); // 腮红

  // 小狗（男方）：奶油黄 + 棕垂耳 + 蓝围巾
  static const Color dogFur = Color(0xFFFFF1D6); // 奶油黄
  static const Color dogEar = Color(0xFFB07A4F); // 棕垂耳
  static const Color dogEarInner = Color(0xFFC98F62); // 耳内浅棕
  static const Color scarf = Color(0xFF8FB6D9); // 蓝围巾
  static const Color scarfDark = Color(0xFF6E97BE); // 围巾深

  // 五官
  static const Color nosePink = Color(0xFFF0A0AF); // 猫鼻粉
  static const Color noseDark = Color(0xFF4A3B36); // 狗鼻黑
  static const Color eyeDark = Color(0xFF3E353A); // 眼珠
  static const Color eyeShine = Colors.white; // 高光
  static const Color mouthDark = Color(0xFF7A5458); // 嘴
  static const Color heart = Color(0xFFE8809B); // 爱心
}

/// 角色类型
enum CartoonRole { cat, dog }

/// 表情类型（对应 App 的心情）
enum CartoonMood { happy, love, calm, sad, angry, sleepy, normal }

/// 动画参数包：驱动呼吸、摆尾、耳朵、眨眼、表情
class CartoonAnim {
  final double breath; // 0..1 呼吸相位
  final double tail; // 0..1 尾巴摆动相位
  final double ear; // 0..1 耳朵抖动相位
  final double blink; // 0..1 眨眼程度（1=全闭）
  final CartoonMood mood;

  const CartoonAnim({
    this.breath = 0,
    this.tail = 0,
    this.ear = 0,
    this.blink = 0,
    this.mood = CartoonMood.normal,
  });

  static const idle = CartoonAnim();

  CartoonAnim copyWith({
    double? breath,
    double? tail,
    double? ear,
    double? blink,
    CartoonMood? mood,
  }) {
    return CartoonAnim(
      breath: breath ?? this.breath,
      tail: tail ?? this.tail,
      ear: ear ?? this.ear,
      blink: blink ?? this.blink,
      mood: mood ?? this.mood,
    );
  }
}

/// 把心情 emoji 转成 [CartoonMood]
CartoonMood moodFromEmoji(String emoji) {
  switch (emoji) {
    case '🥰':
      return CartoonMood.love;
    case '😌':
      return CartoonMood.calm;
    case '😢':
      return CartoonMood.sad;
    case '😤':
      return CartoonMood.angry;
    case '😴':
      return CartoonMood.sleepy;
    case '😊':
      return CartoonMood.happy;
    case '😐':
    case '🙂':
      return CartoonMood.normal;
    default:
      return CartoonMood.happy;
  }
}

/// 单个卡通角色（猫或狗），可传动画参数。
///
/// 用 [SizedBox] 指定尺寸；内部在 [size] 里按归一化坐标绘制，任何尺寸都不糊。
class CartoonCharacter extends StatelessWidget {
  final CartoonRole role;
  final CartoonAnim anim;
  final bool showHeart; // 头顶爱心（进场/恋爱）

  const CartoonCharacter({
    super.key,
    required this.role,
    this.anim = CartoonAnim.idle,
    this.showHeart = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _CartoonPainter(role, anim, showHeart));
  }
}

// ---------------------------------------------------------------------------
// 绘制实现
// ---------------------------------------------------------------------------
class _CartoonPainter extends CustomPainter {
  final CartoonRole role;
  final CartoonAnim anim;
  final bool showHeart;

  _CartoonPainter(this.role, this.anim, this.showHeart);

  @override
  void paint(Canvas canvas, Size size) {
    // 以较小边为基准做归一化坐标系，中心为原点，y 向上（便于对称绘制）
    final s = math.min(size.width, size.height);
    final scale = s / 200.0; // 设计画布 200x200
    final cx = size.width / 2;
    final cy = size.height / 2;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale, -scale); // y 轴翻转，向上为正

    // 呼吸：整体轻微上下
    final breathDy = math.sin(anim.breath * 2 * math.pi) * 3.0;
    canvas.translate(0, breathDy);

    final isCat = role == CartoonRole.cat;
    final fur = isCat ? CartoonPalette.catFur : CartoonPalette.dogFur;

    // 尾部摆动相位（sin）
    final tailAngle = math.sin(anim.tail * 2 * math.pi);
    // 耳朵抖动
    final earShake = math.sin(anim.ear * 2 * math.pi) * 0.05;

    _drawTail(canvas, isCat, fur, tailAngle);

    if (isCat) {
      _drawCatBody(canvas, fur);
      _drawCatEars(canvas, earShake);
      _drawCatHead(canvas, fur, earShake);
    } else {
      _drawDogBody(canvas, fur);
      _drawDogEars(canvas, earShake);
      _drawDogHead(canvas, fur);
    }

    // 四肢（前爪）画在身体前
    _drawLimbs(canvas, isCat, fur);

    // 表情（眼鼻嘴，含眨眼）
    _drawFace(canvas, isCat);

    // 头顶爱心
    if (showHeart) {
      _drawHeart(canvas, Offset(0, isCat ? 92 : 88));
    }

    canvas.restore();
  }

  // ---- 尾巴 ----
  void _drawTail(Canvas canvas, bool isCat, Color fur, double angle) {
    final paint = Paint()
      ..color = fur
      ..style = PaintingStyle.fill;
    final outline = Paint()
      ..color = CartoonPalette.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final path = Path();
    if (isCat) {
      // 猫尾：右侧翘起，左右摆（绕根部旋转）
      canvas.save();
      canvas.translate(48, -28);
      canvas.rotate(angle * 0.35);
      path.moveTo(0, 0);
      path.cubicTo(26, 10, 30, 48, 16, 62);
      path.cubicTo(12, 66, 6, 66, 2, 62);
      path.cubicTo(-8, 50, -2, 18, 0, 0);
      path.close();
      canvas.drawPath(path, paint);
      canvas.drawPath(path, outline);
      // 尾尖橘斑
      canvas.restore();
    } else {
      // 狗尾：身后摇
      canvas.save();
      canvas.translate(-48, -24);
      canvas.rotate(angle * 0.5);
      path.moveTo(0, 0);
      path.cubicTo(-18, 16, -16, 40, -8, 50);
      path.cubicTo(-5, 54, -1, 54, 1, 50);
      path.cubicTo(6, 38, 2, 14, 0, 0);
      path.close();
      canvas.drawPath(path, paint);
      canvas.drawPath(path, outline);
      canvas.restore();
    }
  }

  // ---- 猫身体 ----
  void _drawCatBody(Canvas canvas, Color fur) {
    final body = Path()
      ..moveTo(-42, -30)
      ..cubicTo(-56, -30, -58, 0, -54, 20)
      ..cubicTo(-50, 40, -30, 48, 0, 48)
      ..cubicTo(30, 48, 50, 40, 54, 20)
      ..cubicTo(58, 0, 56, -30, 42, -30)
      ..cubicTo(20, -42, -20, -42, -42, -30)
      ..close();
    canvas.drawPath(body, Paint()..color = fur);
    canvas.drawPath(body, _outline());

    // 肚皮浅色
    final belly = Path()
      ..moveTo(-18, 6)
      ..cubicTo(-12, 40, 12, 40, 18, 6)
      ..cubicTo(12, 20, -12, 20, -18, 6)
      ..close();
    canvas.drawPath(belly, Paint()..color = const Color(0xFFFFFBF4));
  }

  // ---- 猫耳 ----
  void _drawCatEars(Canvas canvas, double shake) {
    final fur = CartoonPalette.catFur;
    final inner = CartoonPalette.catEarInner;
    // 左耳
    canvas.save();
    canvas.translate(-24, 40);
    canvas.rotate(shake);
    canvas.drawPath(_earPath(), Paint()..color = fur);
    canvas.drawPath(_earPath(), _outline());
    canvas.drawPath(_earInnerPath(), Paint()..color = inner);
    canvas.restore();
    // 右耳
    canvas.save();
    canvas.translate(24, 40);
    canvas.rotate(-shake);
    canvas.drawPath(_earPath(), Paint()..color = fur);
    canvas.drawPath(_earPath(), _outline());
    canvas.drawPath(_earInnerPath(), Paint()..color = inner);
    canvas.restore();
  }

  Path _earPath() => Path()
    ..moveTo(0, 6)
    ..cubicTo(-14, 18, -18, 34, -16, 44)
    ..cubicTo(-8, 40, 0, 34, 0, 6)
    ..close();

  Path _earInnerPath() => Path()
    ..moveTo(0, 10)
    ..cubicTo(-9, 20, -11, 30, -10, 36)
    ..cubicTo(-6, 33, -2, 28, 0, 10)
    ..close();

  // ---- 猫头 ----
  void _drawCatHead(Canvas canvas, Color fur, double shake) {
    canvas.save();
    canvas.translate(0, 30);
    canvas.rotate(shake * 0.3);
    final head = Path()
      ..moveTo(-34, 0)
      ..cubicTo(-34, -22, -20, -32, 0, -32)
      ..cubicTo(20, -32, 34, -22, 34, 0)
      ..cubicTo(34, 18, 20, 28, 0, 28)
      ..cubicTo(-20, 28, -34, 18, -34, 0)
      ..close();
    canvas.drawPath(head, Paint()..color = fur);
    canvas.drawPath(head, _outline());

    // 额头橘斑（三道小斑）
    final patch = Paint()..color = CartoonPalette.catPatch;
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, 8), width: 10, height: 6), patch);
    canvas.drawOval(Rect.fromCenter(center: const Offset(-12, 2), width: 8, height: 5), patch);
    canvas.drawOval(Rect.fromCenter(center: const Offset(12, 2), width: 8, height: 5), patch);

    // 蝴蝶结
    _drawBow(canvas);

    // 腮红
    final blush = Paint()..color = CartoonPalette.blush;
    canvas.drawOval(Rect.fromCenter(center: const Offset(-20, -2), width: 12, height: 8), blush);
    canvas.drawOval(Rect.fromCenter(center: const Offset(20, -2), width: 12, height: 8), blush);
    canvas.restore();
  }

  void _drawBow(Canvas canvas) {
    final bow = CartoonPalette.catBow;
    // 左蝶
    canvas.drawPath(
        Path()
          ..moveTo(0, 22)
          ..cubicTo(-8, 28, -16, 28, -18, 22)
          ..cubicTo(-18, 16, -10, 14, 0, 22)
          ..close(),
        Paint()..color = bow);
    // 右蝶
    canvas.drawPath(
        Path()
          ..moveTo(0, 22)
          ..cubicTo(8, 28, 16, 28, 18, 22)
          ..cubicTo(18, 16, 10, 14, 0, 22)
          ..close(),
        Paint()..color = bow);
    // 中结
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, 21), width: 8, height: 8), Paint()..color = const Color(0xFFE07A90));
  }

  // ---- 狗身体 ----
  void _drawDogBody(Canvas canvas, Color fur) {
    final body = Path()
      ..moveTo(-42, -30)
      ..cubicTo(-56, -30, -58, 0, -54, 20)
      ..cubicTo(-50, 40, -30, 48, 0, 48)
      ..cubicTo(30, 48, 50, 40, 54, 20)
      ..cubicTo(58, 0, 56, -30, 42, -30)
      ..cubicTo(20, -42, -20, -42, -42, -30)
      ..close();
    canvas.drawPath(body, Paint()..color = fur);
    canvas.drawPath(body, _outline());

    final belly = Path()
      ..moveTo(-18, 6)
      ..cubicTo(-12, 40, 12, 40, 18, 6)
      ..cubicTo(12, 20, -12, 20, -18, 6)
      ..close();
    canvas.drawPath(belly, Paint()..color = const Color(0xFFFFFBF4));
  }

  // ---- 狗耳（垂耳）----
  void _drawDogEars(Canvas canvas, double shake) {
    final fur = CartoonPalette.dogEar;
    final inner = CartoonPalette.dogEarInner;
    // 左垂耳
    canvas.save();
    canvas.translate(-28, 34);
    canvas.rotate(shake);
    canvas.drawPath(
        Path()
          ..moveTo(0, 8)
          ..cubicTo(-16, 12, -22, 4, -20, -10)
          ..cubicTo(-14, -8, -6, -4, 0, 8)
          ..close(),
        Paint()..color = fur);
    canvas.drawPath(
        Path()
          ..moveTo(0, 8)
          ..cubicTo(-16, 12, -22, 4, -20, -10)
          ..cubicTo(-14, -8, -6, -4, 0, 8)
          ..close(),
        _outline());
    canvas.restore();
    // 右垂耳
    canvas.save();
    canvas.translate(28, 34);
    canvas.rotate(-shake);
    canvas.drawPath(
        Path()
          ..moveTo(0, 8)
          ..cubicTo(16, 12, 22, 4, 20, -10)
          ..cubicTo(14, -8, 6, -4, 0, 8)
          ..close(),
        Paint()..color = fur);
    canvas.drawPath(
        Path()
          ..moveTo(0, 8)
          ..cubicTo(16, 12, 22, 4, 20, -10)
          ..cubicTo(14, -8, 6, -4, 0, 8)
          ..close(),
        _outline());
    canvas.restore();
  }

  // ---- 狗头 ----
  void _drawDogHead(Canvas canvas, Color fur) {
    canvas.save();
    canvas.translate(0, 30);
    final head = Path()
      ..moveTo(-34, 0)
      ..cubicTo(-34, -22, -20, -32, 0, -32)
      ..cubicTo(20, -32, 34, -22, 34, 0)
      ..cubicTo(34, 18, 20, 28, 0, 28)
      ..cubicTo(-20, 28, -34, 18, -34, 0)
      ..close();
    canvas.drawPath(head, Paint()..color = fur);
    canvas.drawPath(head, _outline());

    // 围巾
    final scarf = CartoonPalette.scarf;
    canvas.drawPath(
        Path()
          ..moveTo(-24, -18)
          ..cubicTo(-8, -12, 8, -12, 24, -18)
          ..cubicTo(24, -12, 8, -6, 0, -6)
          ..cubicTo(-8, -6, -24, -12, -24, -18)
          ..close(),
        Paint()..color = scarf);
    canvas.drawPath(
        Path()
          ..moveTo(-24, -18)
          ..cubicTo(-8, -12, 8, -12, 24, -18)
          ..cubicTo(24, -12, 8, -6, 0, -6)
          ..cubicTo(-8, -6, -24, -12, -24, -18)
          ..close(),
        _outline());
    // 围巾尾
    canvas.drawPath(
        Path()
          ..moveTo(8, -6)
          ..cubicTo(10, 2, 12, 6, 14, 12)
          ..cubicTo(18, 8, 18, 0, 16, -6)
          ..close(),
        Paint()..color = CartoonPalette.scarfDark);

    // 腮红
    final blush = Paint()..color = CartoonPalette.blush;
    canvas.drawOval(Rect.fromCenter(center: const Offset(-20, -2), width: 12, height: 8), blush);
    canvas.drawOval(Rect.fromCenter(center: const Offset(20, -2), width: 12, height: 8), blush);
    canvas.restore();
  }

  // ---- 前爪 ----
  void _drawLimbs(Canvas canvas, bool isCat, Color fur) {
    final paw = Path()
      ..moveTo(-20, -6)
      ..cubicTo(-26, -6, -28, 6, -22, 8)
      ..cubicTo(-16, 10, -10, 6, -12, 0)
      ..close();
    final pawR = Path()
      ..moveTo(20, -6)
      ..cubicTo(26, -6, 28, 6, 22, 8)
      ..cubicTo(16, 10, 10, 6, 12, 0)
      ..close();
    canvas.drawPath(paw, Paint()..color = fur);
    canvas.drawPath(paw, _outline());
    canvas.drawPath(pawR, Paint()..color = fur);
    canvas.drawPath(pawR, _outline());
  }

  // ---- 表情 ----
  void _drawFace(Canvas canvas, bool isCat) {
    final mood = anim.mood;
    final eyeY = 34.0;
    final eyeDx = 14.0;
    final blink = anim.blink;

    // 眨眼：把睁眼程度插值到闭眼
    final eyeColor = CartoonPalette.eyeDark;

    if (mood == CartoonMood.happy || mood == CartoonMood.normal) {
      _drawEyeOpen(canvas, Offset(-eyeDx, eyeY), blink, eyeColor, isCat);
      _drawEyeOpen(canvas, Offset(eyeDx, eyeY), blink, eyeColor, isCat);
    } else if (mood == CartoonMood.love) {
      _drawEyeHeart(canvas, Offset(-eyeDx, eyeY));
      _drawEyeHeart(canvas, Offset(eyeDx, eyeY));
    } else if (mood == CartoonMood.calm || mood == CartoonMood.sleepy) {
      _drawEyeClosed(canvas, Offset(-eyeDx, eyeY));
      _drawEyeClosed(canvas, Offset(eyeDx, eyeY));
    } else if (mood == CartoonMood.sad) {
      _drawEyeSad(canvas, Offset(-eyeDx, eyeY));
      _drawEyeSad(canvas, Offset(eyeDx, eyeY));
    } else if (mood == CartoonMood.angry) {
      _drawEyeAngry(canvas, Offset(-eyeDx, eyeY));
      _drawEyeAngry(canvas, Offset(eyeDx, eyeY));
    }

    // 鼻
    final noseColor = isCat ? CartoonPalette.nosePink : CartoonPalette.noseDark;
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 24), width: 8, height: 6),
        Paint()..color = noseColor);

    // 嘴
    final mouth = Paint()
      ..color = CartoonPalette.mouthDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    if (mood == CartoonMood.sad || mood == CartoonMood.angry) {
      // 撇嘴
      final m = Path()..moveTo(-7, 20)..quadraticBezierTo(0, 16, 7, 20);
      canvas.drawPath(m, mouth);
    } else if (mood == CartoonMood.sleepy) {
      final m = Path()..moveTo(-4, 21)..quadraticBezierTo(0, 19, 4, 21);
      canvas.drawPath(m, mouth);
    } else {
      // 微笑
      final m = Path()..moveTo(-7, 22)..quadraticBezierTo(0, 28, 7, 22);
      canvas.drawPath(m, mouth);
    }

    // 困倦 Zzz / 难过泪珠
    if (mood == CartoonMood.sleepy) {
      _drawZzz(canvas, Offset(30, 46));
    }
    if (mood == CartoonMood.sad) {
      _drawTear(canvas, Offset(-16, 28));
      _drawTear(canvas, Offset(16, 28));
    }
  }

  void _drawEyeOpen(Canvas canvas, Offset c, double blink, Color eyeColor, bool isCat) {
    // blink 0=睁 1=闭
    final h = 9.0 * (1 - blink) + 1.0;
    if (h <= 1.5) {
      // 全闭
      canvas.drawLine(
          c - const Offset(4, 0), c + const Offset(4, 0),
          Paint()
            ..color = eyeColor
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round);
      return;
    }
    final eye = Path()
      ..moveTo(c.dx - 4, c.dy)
      ..cubicTo(c.dx - 4, c.dy - h, c.dx + 4, c.dy - h, c.dx + 4, c.dy)
      ..cubicTo(c.dx + 4, c.dy + h, c.dx - 4, c.dy + h, c.dx - 4, c.dy)
      ..close();
    canvas.drawPath(eye, Paint()..color = eyeColor);
    // 高光
    canvas.drawOval(
        Rect.fromCenter(center: c + const Offset(1, -2), width: 3, height: 3),
        Paint()..color = CartoonPalette.eyeShine);
  }

  void _drawEyeHeart(Canvas canvas, Offset c) {
    final h = CartoonPalette.heart;
    final heart = Path()
      ..moveTo(c.dx, c.dy + 4)
      ..cubicTo(c.dx - 6, c.dy - 1, c.dx - 4, c.dy - 5, c.dx, c.dy - 1)
      ..cubicTo(c.dx + 4, c.dy - 5, c.dx + 6, c.dy - 1, c.dx, c.dy + 4)
      ..close();
    canvas.drawPath(heart, Paint()..color = h);
  }

  void _drawEyeClosed(Canvas canvas, Offset c) {
    canvas.drawPath(
        Path()
          ..moveTo(c.dx - 5, c.dy)
          ..quadraticBezierTo(c.dx, c.dy - 4, c.dx + 5, c.dy),
        Paint()
          ..color = CartoonPalette.eyeDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round);
  }

  void _drawEyeSad(Canvas canvas, Offset c) {
    _drawEyeClosed(canvas, c);
  }

  void _drawEyeAngry(Canvas canvas, Offset c) {
    // 竖眼 + 斜眉
    canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - 5)
          ..lineTo(c.dx, c.dy + 2),
        Paint()
          ..color = CartoonPalette.eyeDark
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round);
    canvas.drawLine(
        c - const Offset(5, 6), c + const Offset(0, 2),
        Paint()
          ..color = CartoonPalette.eyeDark
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round);
  }

  void _drawZzz(Canvas canvas, Offset c) {
    final p = Paint()
      ..color = CartoonPalette.eyeDark
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c, c + const Offset(6, 6), p);
    canvas.drawLine(c + const Offset(6, 0), c + const Offset(12, 6), p);
    canvas.drawLine(c + const Offset(12, 0), c + const Offset(18, 6), p);
  }

  void _drawTear(Canvas canvas, Offset c) {
    canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..cubicTo(c.dx, c.dy + 6, c.dx - 3, c.dy + 9, c.dx, c.dy + 12)
          ..cubicTo(c.dx + 3, c.dy + 9, c.dx, c.dy + 6, c.dx, c.dy)
          ..close(),
        Paint()..color = const Color(0xFF8FC6E8));
  }

  void _drawHeart(Canvas canvas, Offset c) {
    final h = CartoonPalette.heart;
    final heart = Path()
      ..moveTo(c.dx, c.dy + 8)
      ..cubicTo(c.dx - 12, c.dy - 2, c.dx - 8, c.dy - 10, c.dx, c.dy - 2)
      ..cubicTo(c.dx + 8, c.dy - 10, c.dx + 12, c.dy - 2, c.dx, c.dy + 8)
      ..close();
    canvas.drawPath(heart, Paint()..color = h);
  }

  Paint _outline() => Paint()
    ..color = CartoonPalette.outline
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  @override
  bool shouldRepaint(covariant _CartoonPainter old) =>
      old.role != role || old.anim != anim || old.showHeart != showHeart;
}

// ---------------------------------------------------------------------------
// 一个自带循环动画的猫狗角色组件（呼吸 + 摆尾 + 眨眼 + 耳朵），可指定心情
// ---------------------------------------------------------------------------
class AnimatedCartoon extends StatefulWidget {
  final CartoonRole role;
  final CartoonMood mood;
  final bool showHeart;
  final double size;

  const AnimatedCartoon({
    super.key,
    required this.role,
    this.mood = CartoonMood.happy,
    this.showHeart = false,
    this.size = 140,
  });

  @override
  State<AnimatedCartoon> createState() => _AnimatedCartoonState();
}

class _AnimatedCartoonState extends State<AnimatedCartoon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          // 眨眼：周期约 3.2s，每次眨眼 0.12s
          final blinkPhase = (t * 4) % 1.0;
          final blink = blinkPhase > 0.96 ? ((blinkPhase - 0.96) / 0.04).clamp(0.0, 1.0) : 0.0;
          final anim = CartoonAnim(
            breath: t,
            tail: t * 2, // 尾巴摆动更快
            ear: t * 3, // 偶尔抖动（这里持续小抖动，后期可加节律）
            blink: blink,
            mood: widget.mood,
          );
          return CartoonCharacter(
            role: widget.role,
            anim: anim,
            showHeart: widget.showHeart,
          );
        },
      ),
    );
  }
}
