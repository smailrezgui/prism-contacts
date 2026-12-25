import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Matches the screenshot's bottom "Place Bid  > > > >" swipe pill,
/// adapted into an interactive Slide-to-Call button.
class SlideToCall extends StatefulWidget {
  final String label;
  final VoidCallback onSlideComplete;

  const SlideToCall({
    super.key,
    this.label = 'Slide to Call',
    required this.onSlideComplete,
  });

  @override
  State<SlideToCall> createState() => _SlideToCallState();
}

class _SlideToCallState extends State<SlideToCall>
    with SingleTickerProviderStateMixin {
  late final AnimationController _chevronController;
  double _dragPercent = 0.0;
  bool _triggered = false;

  @override
  void initState() {
    super.initState();
    _chevronController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _chevronController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double height = 60;
    const double thumbWidth = 136;
    const double padding = 5;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxTravel =
            math.max(0.0, constraints.maxWidth - thumbWidth - padding * 2);
        final currentX = padding + (_dragPercent * maxTravel);

        return Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            color: AppTheme.cardDark.withValues(alpha: 0.92),
            border: Border.all(color: AppTheme.cardBorder, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              // Animated trailing chevron arrows
              Positioned(
                right: 22,
                child: AnimatedBuilder(
                  animation: _chevronController,
                  builder: (context, _) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(4, (i) {
                        final wave = (_chevronController.value * 4 - i) % 4;
                        final opacity = wave < 1.2
                            ? (1.0 - wave / 1.2) * 0.85 + 0.15
                            : 0.22;
                        return Padding(
                          padding: const EdgeInsets.only(left: 2),
                          child: Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white.withValues(
                              alpha: (opacity * (1 - _dragPercent * 0.8))
                                  .clamp(0.0, 1.0),
                            ),
                            size: 20,
                          ),
                        );
                      }),
                    );
                  },
                ),
              ),

              // Draggable gradient pill
              Positioned(
                left: currentX,
                child: GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    if (_triggered || maxTravel <= 0) return;
                    setState(() {
                      _dragPercent =
                          (_dragPercent + details.delta.dx / maxTravel)
                              .clamp(0.0, 1.0);
                    });
                    if (_dragPercent > 0.86) {
                      _triggered = true;
                      HapticFeedback.mediumImpact();
                      widget.onSlideComplete();
                      Future.delayed(const Duration(milliseconds: 500), () {
                        if (mounted) {
                          setState(() {
                            _dragPercent = 0.0;
                            _triggered = false;
                          });
                        }
                      });
                    }
                  },
                  onHorizontalDragEnd: (_) {
                    if (!_triggered) {
                      setState(() => _dragPercent = 0.0);
                    }
                  },
                  onTap: () {
                    HapticFeedback.lightImpact();
                    widget.onSlideComplete();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: thumbWidth,
                    height: height - padding * 2,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: AppTheme.activePillGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.accentPink.withValues(alpha: 0.45),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.call_rounded,
                            color: Colors.white, size: 17),
                        const SizedBox(width: 6),
                        Text(
                          widget.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
