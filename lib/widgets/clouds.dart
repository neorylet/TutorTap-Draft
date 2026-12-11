import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Painted drifting clouds.
///
/// Pass [pageListenable] (a PageController's page value) to get a per-page
/// sky mood and a light parallax. Without it the first mood is used.
class Clouds extends StatefulWidget {
  const Clouds({
    super.key,
    this.height = 260,
    this.opacity = 1.0,
    this.pageListenable,
  });

  final double height;
  final double opacity;
  final ValueListenable<double>? pageListenable;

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
      duration: const Duration(seconds: 80),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduced = MediaQuery.disableAnimationsOf(context);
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
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _CloudPainter(
            drift: _controller,
            opacity: widget.opacity,
            page: widget.pageListenable,
          ),
        ),
      ),
    );
  }
}

class _CloudPainter extends CustomPainter {
  _CloudPainter({required this.drift, required this.opacity, this.page})
    : super(
        repaint: page == null
            ? drift
            : Listenable.merge(<Listenable>[drift, page]),
      );

  final Animation<double> drift;
  final double opacity;
  final ValueListenable<double>? page;

  // One sky mood per onboarding page. `speed` is whole laps per drift cycle so
  // the loop never jumps. `depth` scales the parallax.
  static const List<List<_CloudSpec>> _moods = <List<_CloudSpec>>[
    // 0: bright morning
    <_CloudSpec>[
      _CloudSpec(
        y: .08,
        h: 46,
        w: 176,
        speed: 1,
        phase: .00,
        alpha: .60,
        depth: 1.0,
        tint: AppColors.card,
      ),
      _CloudSpec(
        y: .22,
        h: 32,
        w: 124,
        speed: 2,
        phase: .55,
        alpha: .40,
        depth: .6,
        tint: AppColors.card,
      ),
      _CloudSpec(
        y: .54,
        h: 52,
        w: 196,
        speed: 1,
        phase: .28,
        alpha: .52,
        depth: 1.3,
        tint: AppColors.card,
      ),
      _CloudSpec(
        y: .70,
        h: 30,
        w: 112,
        speed: 2,
        phase: .80,
        alpha: .36,
        depth: .7,
        tint: AppColors.card,
      ),
      _CloudSpec(
        y: .86,
        h: 40,
        w: 150,
        speed: 1,
        phase: .42,
        alpha: .42,
        depth: 1.1,
        tint: AppColors.forestSoft,
      ),
    ],
    // 1: calm and high
    <_CloudSpec>[
      _CloudSpec(
        y: .10,
        h: 40,
        w: 190,
        speed: 1,
        phase: .20,
        alpha: .42,
        depth: .8,
        tint: AppColors.card,
      ),
      _CloudSpec(
        y: .34,
        h: 34,
        w: 140,
        speed: 1,
        phase: .72,
        alpha: .30,
        depth: .5,
        tint: AppColors.forestSoft,
      ),
      _CloudSpec(
        y: .66,
        h: 48,
        w: 210,
        speed: 1,
        phase: .46,
        alpha: .40,
        depth: 1.2,
        tint: AppColors.card,
      ),
    ],
    // 2: lively, small and quick, one warm
    <_CloudSpec>[
      _CloudSpec(
        y: .10,
        h: 28,
        w: 104,
        speed: 2,
        phase: .10,
        alpha: .48,
        depth: .7,
        tint: AppColors.card,
      ),
      _CloudSpec(
        y: .28,
        h: 34,
        w: 120,
        speed: 2,
        phase: .62,
        alpha: .44,
        depth: 1.0,
        tint: AppColors.ochreSoft,
      ),
      _CloudSpec(
        y: .50,
        h: 30,
        w: 108,
        speed: 1,
        phase: .35,
        alpha: .40,
        depth: .6,
        tint: AppColors.card,
      ),
      _CloudSpec(
        y: .72,
        h: 38,
        w: 136,
        speed: 2,
        phase: .86,
        alpha: .46,
        depth: 1.3,
        tint: AppColors.card,
      ),
      _CloudSpec(
        y: .88,
        h: 26,
        w: 96,
        speed: 1,
        phase: .18,
        alpha: .34,
        depth: .8,
        tint: AppColors.cardAlt,
      ),
    ],
    // 3: settled, large and low
    <_CloudSpec>[
      _CloudSpec(
        y: .14,
        h: 58,
        w: 214,
        speed: 1,
        phase: .30,
        alpha: .50,
        depth: 1.0,
        tint: AppColors.card,
      ),
      _CloudSpec(
        y: .58,
        h: 64,
        w: 230,
        speed: 1,
        phase: .66,
        alpha: .55,
        depth: 1.4,
        tint: AppColors.card,
      ),
      _CloudSpec(
        y: .80,
        h: 40,
        w: 150,
        speed: 2,
        phase: .05,
        alpha: .40,
        depth: .8,
        tint: AppColors.cardAlt,
      ),
    ],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final double pos = (page?.value ?? 0).clamp(
      0.0,
      (_moods.length - 1).toDouble(),
    );
    final int lo = pos.floor();
    final int hi = pos.ceil();
    final double frac = pos - lo;
    _paintMood(canvas, size, lo, hi == lo ? 1.0 : 1.0 - frac, pos);
    if (hi != lo) _paintMood(canvas, size, hi, frac, pos);
  }

  void _paintMood(
    Canvas canvas,
    Size size,
    int mood,
    double weight,
    double pos,
  ) {
    if (weight <= 0) return;
    final double t = drift.value;
    for (final _CloudSpec c in _moods[mood]) {
      final double span = size.width + c.w * 2;
      final double travel =
          (t * c.speed + c.phase) * span - pos * size.width * 0.16 * c.depth;
      final double x = travel % span - c.w;
      _paintCloud(canvas, Offset(x, size.height * c.y), c, weight);
    }
  }

  void _paintCloud(Canvas canvas, Offset origin, _CloudSpec c, double weight) {
    final Paint paint = Paint()
      ..color = c.tint.withValues(alpha: c.alpha * opacity * weight)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final double h = c.h;
    final double w = c.w;

    // One merged shape per cloud, so overlaps don't double up in opacity.
    final Path path = Path()
      ..addOval(Rect.fromLTWH(origin.dx, origin.dy + h * .42, w, h * .58))
      ..addOval(
        Rect.fromCircle(
          center: Offset(origin.dx + w * .28, origin.dy + h * .44),
          radius: h * .46,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(origin.dx + w * .52, origin.dy + h * .30),
          radius: h * .60,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(origin.dx + w * .76, origin.dy + h * .46),
          radius: h * .40,
        ),
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CloudPainter oldDelegate) =>
      oldDelegate.opacity != opacity ||
      oldDelegate.drift != drift ||
      oldDelegate.page != page;
}

class _CloudSpec {
  const _CloudSpec({
    required this.y,
    required this.h,
    required this.w,
    required this.speed,
    required this.phase,
    required this.alpha,
    required this.depth,
    required this.tint,
  });

  final double y;
  final double h;
  final double w;
  final double speed;
  final double phase;
  final double alpha;
  final double depth;
  final Color tint;
}
