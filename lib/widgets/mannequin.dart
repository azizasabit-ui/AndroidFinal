import 'package:flutter/material.dart';

import '../data/product_photos.dart';
import '../models/product.dart';
import 'garment_painter.dart';

/// Virtual try-on: a neutral retail mannequin wearing the selected garments.
/// Each garment is the same illustration used on the product page,
/// placed on the body; changes fade in/out.
class Mannequin extends StatelessWidget {
  final Product? top;
  final Product? bottom;
  final Product? shoes;
  final Product? accessory;

  const Mannequin({
    super.key,
    this.top,
    this.bottom,
    this.shoes,
    this.accessory,
  });

  Widget _garment(
    Product? p,
    String slot, {
    required double x,
    required double y,
    required double w,
    required double h,
    bool mirror = false,
  }) {
    Widget child;
    if (p == null) {
      child = SizedBox.shrink(key: ValueKey('empty-$slot'));
    } else {
      final paint = CustomPaint(
        size: Size(w, h),
        painter: GarmentPainter(p.garment, p.color),
      );
      child = mirror
          ? Transform.flip(
              key: ValueKey('$slot-${p.id}'), flipX: true, child: paint)
          : KeyedSubtree(key: ValueKey('$slot-${p.id}'), child: paint);
    }
    return Positioned(
      left: x,
      top: y,
      width: w,
      height: h,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (c, anim) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(
              scale: Tween(begin: 0.92, end: 1.0).animate(anim), child: c),
        ),
        child: child,
      ),
    );
  }

  Widget _shoe(double x, bool mirror) {
    final p = shoes;
    final aspect = p?.garment.aspect ?? 2.2;
    const w = 58.0;
    final h = w / aspect;
    return _garment(p, mirror ? 'shoeL' : 'shoeR',
        x: x, y: 346 - h, w: w, h: h, mirror: mirror);
  }

  @override
  Widget build(BuildContext context) {
    final bag = accessory?.garment == GarmentType.backpack ? accessory : null;
    final watch = accessory?.garment == GarmentType.watch ? accessory : null;

    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 200,
        height: 360,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // floor shadow
            Positioned(
              left: 24,
              top: 338,
              child: Container(
                width: 152,
                height: 16,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(50),
                ),
              ),
            ),
            // backpack sits behind the body
            _garment(bag, 'bag', x: 38, y: 46, w: 124, h: 146),
            // body
            Positioned.fill(
              child: CustomPaint(painter: _BodyPainter()),
            ),
            // clothes (bottom first, then shoes, then top over the waist)
            _garment(bottom, 'bottom', x: 57, y: 172, w: 86, h: 160),
            _shoe(42, true),
            _shoe(100, false),
            _garment(top, 'top', x: 24, y: 52, w: 152, h: 142),
            // backpack straps over the shoulders
            Positioned.fill(
              child: AnimatedOpacity(
                opacity: bag == null ? 0 : 1,
                duration: const Duration(milliseconds: 300),
                child: CustomPaint(
                  painter: _StrapsPainter(bag?.color ?? Colors.transparent),
                ),
              ),
            ),
            // watch on the left wrist
            _garment(watch, 'watch', x: 29, y: 150, w: 24, h: 40),
          ],
        ),
      ),
    );
  }
}

/// Flat lay: the outfit laid out on a table (real photos when available).
class OutfitFlatLay extends StatelessWidget {
  final Product? top;
  final Product? bottom;
  final Product? shoes;
  final Product? accessory;

  const OutfitFlatLay({
    super.key,
    this.top,
    this.bottom,
    this.shoes,
    this.accessory,
  });

  Widget _slot(Rect r, IconData icon) {
    return Positioned.fromRect(
      rect: r,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade300, width: 1.5),
        ),
        child: Center(child: Icon(icon, color: Colors.grey.shade300, size: 28)),
      ),
    );
  }

  Widget _item(Product p, Rect r) {
    final drawing = CustomPaint(
      size: r.size,
      painter: GarmentPainter(p.garment, p.color),
    );
    final url = photoUrlOf(p);
    return Positioned.fromRect(
      rect: r,
      // real photo when there is a link, drawing otherwise / on error
      child: url == null
          ? drawing
          : Image.network(
              url,
              fit: BoxFit.contain,
              webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
              errorBuilder: (_, __, ___) => drawing,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : drawing,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const topRect = Rect.fromLTWH(20, 6, 160, 149);
    const bottomRect = Rect.fromLTWH(20, 162, 80, 145);
    const accSlot = Rect.fromLTWH(108, 162, 80, 86);

    final children = <Widget>[];

    children.add(top == null
        ? _slot(topRect, ProductCategory.top.icon)
        : _item(top!, topRect));
    children.add(bottom == null
        ? _slot(bottomRect, ProductCategory.bottom.icon)
        : _item(bottom!, bottomRect));

    final acc = accessory;
    if (acc == null) {
      children.add(_slot(accSlot, ProductCategory.accessory.icon));
    } else if (acc.garment == GarmentType.watch) {
      children.add(_item(acc, const Rect.fromLTWH(129, 166, 38, 63)));
    } else {
      children.add(_item(acc, const Rect.fromLTWH(115, 164, 66, 78)));
    }

    final s = shoes;
    if (s == null) {
      children.add(_slot(const Rect.fromLTWH(108, 254, 84, 44), ProductCategory.shoes.icon));
      children.add(_slot(const Rect.fromLTWH(108, 302, 84, 44), ProductCategory.shoes.icon));
    } else {
      final h = 70 / s.garment.aspect;
      children.add(_item(s, Rect.fromLTWH(115, 256, 70, h)));
      children.add(_item(s, Rect.fromLTWH(115, 256 + h + 6, 70, h)));
    }

    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 200,
        height: 360,
        child: Stack(clipBehavior: Clip.none, children: children),
      ),
    );
  }
}

/// Neutral matte "retail mannequin" body: tapered limbs, waist, shoulders,
/// soft volume shading. Anchors match the garment placement above.
class _BodyPainter extends CustomPainter {
  static const _shadow = Color(0xFFB7B1A7);
  static const _mid = Color(0xFFD9D4CC);
  static const _light = Color(0xFFEEEAE3);
  static const _edge = Color(0xFFA8A296);

  void _part(Canvas canvas, Path path) {
    final b = path.getBounds();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [_shadow, _light, _mid, _shadow],
          stops: [0, 0.35, 0.7, 1],
        ).createShader(b),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _edge,
    );
  }

  Path _leg(bool right) {
    double x(double v) => right ? 200 - v : v;
    return Path()
      ..moveTo(x(67), 180)
      ..cubicTo(x(61), 230, x(65), 275, x(73), 332)
      ..lineTo(x(91), 332)
      ..cubicTo(x(95), 275, x(98), 235, x(99), 205)
      ..lineTo(x(99), 180)
      ..close();
  }

  Path _arm(bool right) {
    double x(double v) => right ? 200 - v : v;
    return Path()
      ..moveTo(x(60), 64)
      ..cubicTo(x(50), 66, x(44), 90, x(42), 118)
      ..cubicTo(x(40), 140, x(38), 155, x(37), 168)
      ..lineTo(x(49), 170)
      ..cubicTo(x(51), 150, x(53), 130, x(56), 112)
      ..cubicTo(x(60), 96, x(66), 80, x(68), 68)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    // legs + feet
    _part(canvas, _leg(false));
    _part(canvas, _leg(true));
    _part(canvas, Path()..addOval(const Rect.fromLTRB(58, 328, 100, 346)));
    _part(canvas, Path()..addOval(const Rect.fromLTRB(100, 328, 142, 346)));

    // arms + hands (behind torso)
    _part(canvas, _arm(false));
    _part(canvas, _arm(true));
    _part(canvas, Path()..addOval(const Rect.fromLTRB(34, 166, 52, 190)));
    _part(canvas, Path()..addOval(const Rect.fromLTRB(148, 166, 166, 190)));

    // torso: shoulders, ribcage, waist, hips
    _part(
      canvas,
      Path()
        ..moveTo(92, 58)
        ..cubicTo(80, 60, 68, 60, 61, 66)
        ..cubicTo(60, 85, 66, 105, 70, 120)
        ..cubicTo(74, 135, 74, 150, 72, 165)
        ..cubicTo(68, 175, 64, 182, 66, 190)
        ..lineTo(134, 190)
        ..cubicTo(136, 182, 132, 175, 128, 165)
        ..cubicTo(126, 150, 126, 135, 130, 120)
        ..cubicTo(134, 105, 140, 85, 139, 66)
        ..cubicTo(132, 60, 120, 60, 108, 58)
        ..close(),
    );

    // neck
    _part(canvas,
        Path()..addRRect(RRect.fromLTRBR(91, 38, 109, 64, const Radius.circular(7))));

    // head (egg shape, no face: a retail mannequin)
    _part(
      canvas,
      Path()
        ..moveTo(100, 0)
        ..cubicTo(122, 0, 122, 30, 110, 44)
        ..quadraticBezierTo(100, 52, 90, 44)
        ..cubicTo(78, 30, 78, 0, 100, 0)
        ..close(),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StrapsPainter extends CustomPainter {
  final Color color;
  const _StrapsPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = shade(color, -0.28);
    for (final x in [66.0, 124.0]) {
      canvas.drawRRect(
          RRect.fromLTRBR(x, 54, x + 10, 150, const Radius.circular(5)), p);
    }
  }

  @override
  bool shouldRepaint(covariant _StrapsPainter old) => old.color != color;
}
