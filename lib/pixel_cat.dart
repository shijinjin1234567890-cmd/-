import 'package:flutter/material.dart';
import 'cat_art_data.dart';

export 'cat_art_data.dart';

/// Flutter 调色板（由纯 Dart 的 int 颜色转成 Color）
final Map<String, Color> catPalette = {
  for (final e in CatArt.palette.entries) e.key: Color(e.value),
};

/// 把字符画渲染成像素图。pixel = 每个像素的边长（逻辑像素）。
class PixelSprite extends StatelessWidget {
  final List<String> rows;
  final double pixel;

  /// 临时覆盖调色板（比如整体染成白色）
  final Map<String, Color>? colors;

  const PixelSprite({super.key, required this.rows, this.pixel = 3, this.colors});

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    // 吸附到整数物理像素，保证边缘锐利
    final p = (pixel * dpr).roundToDouble() / dpr;
    return SizedBox(
      width: rows.first.length * p,
      height: rows.length * p,
      child: CustomPaint(painter: _PixelPainter(rows, p, colors ?? catPalette)),
    );
  }
}

class _PixelPainter extends CustomPainter {
  final List<String> rows;
  final double p;
  final Map<String, Color> palette;
  _PixelPainter(this.rows, this.p, this.palette);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < rows.length; y++) {
      final row = rows[y];
      for (var x = 0; x < row.length; x++) {
        final c = palette[row[x]];
        if (c == null) continue;
        paint.color = c;
        canvas.drawRect(Rect.fromLTWH(x * p, y * p, p, p), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelPainter old) =>
      old.rows != rows || old.p != p || old.palette != palette;
}

/// 会摆尾巴的像素猫
class PixelCat extends StatefulWidget {
  final double pixel;
  const PixelCat({super.key, this.pixel = 4});

  @override
  State<PixelCat> createState() => _PixelCatState();
}

class _PixelCatState extends State<PixelCat> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => PixelSprite(
        rows: (_c.value * 2).floor() % 2 == 0 ? CatArt.sitA : CatArt.sitB,
        pixel: widget.pixel,
      ),
    );
  }
}

/// 猫头（按心情换表情）
class PixelCatHead extends StatelessWidget {
  final String mood;
  final double pixel;
  const PixelCatHead({super.key, this.mood = 'normal', this.pixel = 2.5});

  @override
  Widget build(BuildContext context) {
    final rows = mood == 'normal' ? CatArt.headNormal() : CatArt.headForMood(mood);
    return PixelSprite(rows: rows, pixel: pixel);
  }
}

/// 爪印
class PixelPaw extends StatelessWidget {
  final double pixel;
  final Map<String, Color>? colors;
  const PixelPaw({super.key, this.pixel = 2, this.colors});

  @override
  Widget build(BuildContext context) => PixelSprite(rows: CatArt.paw, pixel: pixel, colors: colors);
}

/// 爱心
class PixelHeart extends StatelessWidget {
  final double pixel;
  final Map<String, Color>? colors;
  const PixelHeart({super.key, this.pixel = 2, this.colors});

  @override
  Widget build(BuildContext context) => PixelSprite(rows: CatArt.heart, pixel: pixel, colors: colors);
}

/// 蜷着睡觉的猫
class PixelCatSleep extends StatelessWidget {
  final double pixel;
  const PixelCatSleep({super.key, this.pixel = 3});

  @override
  Widget build(BuildContext context) => PixelSprite(rows: CatArt.sleep, pixel: pixel);
}
