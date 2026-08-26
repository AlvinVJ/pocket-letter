import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pocket_letter_reader/theme.dart';

const _stageWidth = 280.0;
const _stageHeight = 300.0;
const _envelopeWidth = 260.0;
const _envelopeHeight = 168.0;
const _flapHeight = 110.0;
const _paperWidth = 208.0;
const _paperHeight = 120.0;

class EnvelopeOpen extends StatefulWidget {
  const EnvelopeOpen({super.key, required this.name, required this.onDone});

  final String name;
  final VoidCallback onDone;

  @override
  State<EnvelopeOpen> createState() => _EnvelopeOpenState();
}

class _EnvelopeOpenState extends State<EnvelopeOpen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 2200),
    vsync: this,
  );

  late final Animation<double> _appear = _stage(0.0, 0.20, Curves.easeOut);
  late final Animation<double> _seal = _stage(0.20, 0.32, Curves.easeIn);
  late final Animation<double> _flap = _stage(0.30, 0.58, Curves.easeInOutCubic);
  late final Animation<double> _lift = _stage(0.54, 0.88, Curves.easeOutCubic);
  late final Animation<double> _leave = _stage(0.88, 1.0, Curves.easeIn);

  bool _finished = false;

  Animation<double> _stage(double begin, double end, Curve curve) {
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(begin, end, curve: curve),
    );
  }

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) _finish();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start() {
    if (!mounted) return;
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _finish();
      return;
    }
    _controller.forward();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: kBackground,
      child: GestureDetector(
        onTap: _finish,
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final appear = _appear.value;
              final leave = _leave.value;
              return Opacity(
                opacity: (appear * (1 - leave)).clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 0.92 + 0.08 * appear + 0.10 * leave,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: _stageWidth,
                        height: _stageHeight,
                        child: _buildEnvelope(),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'A letter for ${widget.name}',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 14,
                          letterSpacing: 0.7,
                          fontWeight: FontWeight.w500,
                          color: kPrimary.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildEnvelope() {
    const envelopeLeft = (_stageWidth - _envelopeWidth) / 2;
    const envelopeTop = _stageHeight - _envelopeHeight;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: envelopeLeft,
          top: envelopeTop,
          width: _envelopeWidth,
          height: _envelopeHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: kSecondaryContainer,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kOutlineVariant.withValues(alpha: 0.5)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14695B5B),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: (_stageWidth - _paperWidth) / 2,
          top: _stageHeight - _paperHeight - 24 - _lift.value * 176,
          width: _paperWidth,
          height: _paperHeight,
          child: const _PaperPeek(),
        ),
        Positioned(
          left: envelopeLeft,
          top: envelopeTop,
          width: _envelopeWidth,
          height: _envelopeHeight,
          child: CustomPaint(painter: _FrontPainter()),
        ),
        Positioned(
          left: envelopeLeft,
          top: envelopeTop,
          width: _envelopeWidth,
          height: _flapHeight,
          child: Opacity(
            opacity: (1 - _lift.value).clamp(0.0, 1.0),
            child: Transform(
              alignment: Alignment.topCenter,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0013)
                ..rotateX(-_flap.value * math.pi * 0.94),
              child: CustomPaint(painter: _FlapPainter()),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: envelopeTop + _flapHeight - 13,
          child: Center(
            child: Opacity(
              opacity: (1 - _seal.value).clamp(0.0, 1.0),
              child: Transform.scale(
                scale: 1 - 0.25 * _seal.value,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: kPrimary.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.favorite,
                    size: 13,
                    color: kSurfaceLowest,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PaperPeek extends StatelessWidget {
  const _PaperPeek();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: kSurfaceLowest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: kOutlineVariant.withValues(alpha: 0.4)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A695B5B),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_awesome, size: 16, color: kPrimary.withValues(alpha: 0.25)),
          const SizedBox(height: 14),
          _line(1),
          _line(0.86),
          _line(0.62),
        ],
      ),
    );
  }

  Widget _line(double widthFactor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: widthFactor,
        child: Container(
          height: 5,
          decoration: BoxDecoration(
            color: kOutlineVariant.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }
}

/// Opaque front face of the envelope. It must cover the whole envelope so the
/// letter stays hidden inside until it slides up past the top edge.
class _FrontPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(10),
    );
    canvas.drawRRect(
      rrect,
      Paint()..color = Color.lerp(kSecondaryContainer, kPrimary, 0.1)!,
    );

    final apex = Offset(size.width / 2, size.height - 96);
    final crease = Paint()
      ..color = kOutlineVariant.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height), apex, crease);
    canvas.drawLine(Offset(size.width, size.height), apex, crease);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = kOutlineVariant.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_FrontPainter oldDelegate) => false;
}

class _FlapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final flap = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(
      flap,
      Paint()..color = Color.lerp(kSecondaryContainer, kSurfaceLowest, 0.35)!,
    );
    canvas.drawPath(
      flap,
      Paint()
        ..color = kOutlineVariant.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_FlapPainter oldDelegate) => false;
}
