import 'dart:io';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/contact.dart';

Widget _buildAvatarImage(Contact contact, Alignment alignment) {
  final customPath = contact.customAvatarPath;
  if (customPath != null && customPath.isNotEmpty) {
    final file = File(customPath);
    if (file.existsSync()) {
      return Image.file(
        file,
        fit: BoxFit.cover,
        alignment: alignment,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => Image.asset(
          contact.avatarAsset,
          fit: BoxFit.cover,
          alignment: alignment,
          filterQuality: FilterQuality.high,
        ),
      );
    }
  }
  return Image.asset(
    contact.avatarAsset,
    fit: BoxFit.cover,
    alignment: alignment,
    filterQuality: FilterQuality.high,
  );
}

/// A GPU-accelerated living 3D avatar card with continuous floating,
/// subtle 3D perspective tilt, breathing scale, shimmering light sweep,
/// floating particles, and interactive bounce on press.
class LivingAvatarCard extends StatefulWidget {
  final Contact contact;
  final BorderRadius borderRadius;
  final bool showParticles;
  final bool showStatusPulse;
  final double zoomScale;
  final Alignment imageAlignment;

  const LivingAvatarCard({
    super.key,
    required this.contact,
    this.borderRadius = const BorderRadius.all(Radius.circular(22)),
    this.showParticles = true,
    this.showStatusPulse = true,
    this.zoomScale = 1.12,
    this.imageAlignment = Alignment.topCenter,
  });

  @override
  State<LivingAvatarCard> createState() => _LivingAvatarCardState();
}

class _LivingAvatarCardState extends State<LivingAvatarCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _tapBoost = 0.0;

  @override
  void initState() {
    super.initState();
    final ms = (4200 / widget.contact.motionSpeed).round().clamp(2600, 5600);
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: ms),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.contact;
    return GestureDetector(
      onTapDown: (_) => setState(() => _tapBoost = 1.0),
      onTapUp: (_) => setState(() => _tapBoost = 0.0),
      onTapCancel: () => setState(() => _tapBoost = 0.0),
      behavior: HitTestBehavior.translucent,
      child: ClipRRect(
        borderRadius: widget.borderRadius,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: c.gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final t = _controller.value * 2 * math.pi + c.phaseOffset;
              final bobY = math.sin(t) * c.bobAmplitude;
              final driftX = math.cos(t * 0.5) * 3.0;
              final rotZ = math.sin(t * 0.8) * 0.032;
              final rotY = math.sin(t * 0.9) * 0.11;
              final rotX = math.cos(t * 0.7) * 0.06;
              final breathe = 1.0 + math.sin(t * 1.4) * 0.025 + (_tapBoost * 0.04);

              return Stack(
                fit: StackFit.expand,
                children: [
                  // Animated ambient light orb behind avatar
                  Positioned(
                    top: 12 + math.sin(t) * 14,
                    left: 10 + math.cos(t * 0.8) * 16,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                  ),

                  // Moving 3D avatar
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0018)
                      ..translateByDouble(driftX, bobY, 0.0, 1.0)
                      ..rotateY(rotY)
                      ..rotateX(rotX)
                      ..rotateZ(rotZ)
                      ..scaleByDouble(
                        widget.zoomScale * breathe,
                        widget.zoomScale * breathe,
                        1.0,
                        1.0,
                      ),
                    child: child,
                  ),

                  // Subtle diagonal holographic shimmer
                  IgnorePointer(
                    child: FractionalTranslation(
                      translation: Offset(
                        math.sin(t * 0.5) * 1.6,
                        0,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: const Alignment(-1.0, -0.4),
                            end: const Alignment(0.6, 0.4),
                            colors: [
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: 0.16),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  if (widget.showParticles)
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _SparkleParticlesPainter(
                          phase: t,
                          color: Colors.white,
                        ),
                      ),
                    ),

                  if (widget.showStatusPulse)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: _PulsingStatusDot(
                        color: c.statusColor,
                        phase: t,
                      ),
                    ),
                ],
              );
            },
            child: _buildAvatarImage(c, widget.imageAlignment),
          ),
        ),
      ),
    );
  }
}

/// Circular moving avatar for the compare arc carousel & mini handle pills.
class LivingAvatarCircle extends StatefulWidget {
  final Contact contact;
  final double size;
  final bool isSelected;
  final VoidCallback? onTap;

  const LivingAvatarCircle({
    super.key,
    required this.contact,
    this.size = 58,
    this.isSelected = false,
    this.onTap,
  });

  @override
  State<LivingAvatarCircle> createState() => _LivingAvatarCircleState();
}

class _LivingAvatarCircleState extends State<LivingAvatarCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    final ms = (3600 / widget.contact.motionSpeed).round().clamp(2400, 4800);
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: ms),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.contact;
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value * 2 * math.pi + c.phaseOffset;
          final bob = math.sin(t) * (widget.isSelected ? 4.5 : 2.5);
          final tilt = math.sin(t * 0.8) * 0.05;
          final scale = 1.0 + math.sin(t * 1.3) * 0.035;

          return Transform.translate(
            offset: Offset(0, bob),
            child: Container(
              width: widget.size,
              height: widget.size,
              padding: EdgeInsets.all(widget.isSelected ? 3.0 : 1.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: widget.isSelected
                    ? LinearGradient(
                        colors: [
                          c.gradientColors.first,
                          const Color(0xFFEC4899),
                          c.gradientColors.last,
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.35),
                          Colors.white.withValues(alpha: 0.12),
                        ],
                      ),
                boxShadow: widget.isSelected
                    ? [
                        BoxShadow(
                          color: c.gradientColors.first.withValues(alpha: 0.55),
                          blurRadius: 16,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: ClipOval(
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..rotateZ(tilt)
                    ..scaleByDouble(1.15 * scale, 1.15 * scale, 1.0, 1.0),
                  child: child,
                ),
              ),
            ),
          );
        },
        child: _buildAvatarImage(c, Alignment.topCenter),
      ),
    );
  }
}

class _PulsingStatusDot extends StatelessWidget {
  final Color color;
  final double phase;

  const _PulsingStatusDot({required this.color, required this.phase});

  @override
  Widget build(BuildContext context) {
    final pulse = (math.sin(phase * 2) + 1) / 2;
    return SizedBox(
      width: 18,
      height: 18,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 8 + pulse * 10,
            height: 8 + pulse * 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.45 * (1 - pulse * 0.5)),
            ),
          ),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              border: Border.all(color: Colors.white, width: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _SparkleParticlesPainter extends CustomPainter {
  final double phase;
  final Color color;

  _SparkleParticlesPainter({required this.phase, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final pts = [
      Offset(size.width * 0.16, size.height * 0.22),
      Offset(size.width * 0.84, size.height * 0.18),
      Offset(size.width * 0.18, size.height * 0.72),
      Offset(size.width * 0.82, size.height * 0.65),
      Offset(size.width * 0.52, size.height * 0.12),
    ];

    for (int i = 0; i < pts.length; i++) {
      final p = pts[i];
      final localPhase = phase + i * 1.3;
      final dy = math.sin(localPhase) * 6.0;
      final dx = math.cos(localPhase * 0.7) * 3.0;
      final alpha = (0.25 + (math.sin(localPhase * 1.6) + 1) * 0.28).clamp(0.1, 0.85);
      final r = 1.6 + (math.cos(localPhase) + 1) * 1.1;

      paint.color = color.withValues(alpha: alpha);
      canvas.drawCircle(Offset(p.dx + dx, p.dy + dy), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleParticlesPainter oldDelegate) {
    return oldDelegate.phase != phase;
  }
}
