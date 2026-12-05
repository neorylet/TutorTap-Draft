import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class Clouds extends StatefulWidget {
  const Clouds({super.key, this.height = 260, this.opacity = 1.0});

  final double height;
  final double opacity;

  @override
  State<Clouds> createState() => _CloudsState();
}

class _CloudsState extends State<Clouds> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool? _reduced;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 30),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduced = MediaQuery.of(context).disableAnimations;
    if (reduced == _reduced) return;
    _reduced = reduced;
    if (reduced) {
      _controller.stop();
      _controller.value = 0.3;
    } else {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          return CustomPaint(
            painter: _CloudPainter(
              t: _controller.value,
              opacity: widget.opacity,
            ),
          );
        },
      ),
    );
  }
}

class _CloudPainter extends CustomPainter {
  _CloudPainter({required this.t, required this.opacity});

  final double t;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final List<_CloudSpec> clouds = <_CloudSpec>[
      _CloudSpec(y: .14, h: 44, w: 168, speed: .18, phase: .00, alpha: .55),
      _CloudSpec(y: .30, h: 32, w: 120, speed: .36, phase: .55, alpha: .38),
      _CloudSpec(y: .62, h: 50, w: 190, speed: .24, phase: .28, alpha: .50),
      _CloudSpec(y: .78, h: 30, w: 110, speed: .46, phase: .80, alpha: .34),
    ];

    for (final _CloudSpec c in clouds) {
      final double span = size.width + c.w * 2;
      final double x = ((t * c.speed + c.phase) * span) % span - c.w;
      _paintCloud(canvas, Offset(x, size.height * c.y), c);
    }
  }

  void _paintCloud(Canvas canvas, Offset origin, _CloudSpec c) {
    final Paint paint = Paint()
      ..color = AppColors.card.withValues(alpha: c.alpha * opacity)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);

    final double h = c.h;
    final double w = c.w;

    canvas.drawOval(
      Rect.fromLTWH(origin.dx, origin.dy + h * .42, w, h * .58),
      paint,
    );
    canvas.drawCircle(
      Offset(origin.dx + w * .28, origin.dy + h * .44),
      h * .46,
      paint,
    );
    canvas.drawCircle(
      Offset(origin.dx + w * .52, origin.dy + h * .30),
      h * .60,
      paint,
    );
    canvas.drawCircle(
      Offset(origin.dx + w * .76, origin.dy + h * .46),
      h * .40,
      paint,
    );
  }

  @override
  bool shouldRepaint(_CloudPainter oldDelegate) => true;
}

class _CloudSpec {
  const _CloudSpec({
    required this.y,
    required this.h,
    required this.w,
    required this.speed,
    required this.phase,
    required this.alpha,
  });

  final double y;
  final double h;
  final double w;
  final double speed;
  final double phase;
  final double alpha;
}
