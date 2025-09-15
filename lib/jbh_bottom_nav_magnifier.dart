import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// A wrapper widget that provides a long-press lens to select
/// items inside a BottomNavigationBar. The lens can be customized
/// with colors, sizes and animations.
class JbhBottomNavMagnifier extends StatefulWidget {
  /// The index of the currently selected item.
  final int currentIndex;

  /// The animation curve used by lens animations.
  /// Defaults to Curves.easeOut.
  final Curve curve;

  /// Optional shadow elevation effect for the lens overlay.
  /// Also used for subtle shadows elsewhere when applicable.
  /// Defaults to 6. Set to 0 to disable.
  final double elevation;

  /// Optional border radius applied to the magnified item's background shadow
  /// in the bar (if any future effects are added).
  final BorderRadius? borderRadius;

  /// The BottomNavigationBar to decorate.
  final BottomNavigationBar child;

  /// Lens (long-press frame) diameter in logical pixels.
  /// Defaults to 66.
  final double lensDiameter;

  /// Lens frame border width.
  /// Defaults to 2.
  final double lensBorderWidth;

  /// Lens frame border color.
  /// Defaults to Colors.blueAccent.
  final Color lensBorderColor;

  /// Lens frame border color opacity (0..1).
  /// Defaults to 1.0.
  final double lensBorderColorOpacity;

  /// Lens background fill color.
  /// Defaults to Colors.white.
  final Color lensBackgroundColor;

  /// Lens background color opacity (0..1).
  /// Defaults to 0.9.
  final double lensBackgroundColorOpacity;

  /// Lens appearance animation duration.
  /// Defaults to 240ms.
  final Duration lensAppearDuration;

  /// Lens disappear animation duration.
  /// Defaults to 180ms.
  final Duration lensDisappearDuration;

  /// The absolute size (in logical pixels) of the item shown inside the lens.
  /// This controls the detected item's icon size while previewing.
  /// Defaults to 28.
  final double lensDetectedItemSize;

  /// Optional override color applied to the detected item inside the lens.
  /// If not provided, the item's original/ themed color will be used.
  final Color? lensDetectedItemColor;

  /// Opacity (0..1) applied to [lensDetectedItemColor] if provided.
  /// Ignored if [lensDetectedItemColor] is null.
  /// Defaults to 1.0.
  final double lensDetectedItemColorOpacity;

  /// When true, shows a callout/speech bubble with a small tail pointing
  /// to the finger position. When false, shows the regular lens.
  /// Defaults to false.
  final bool calloutBubble;

  const JbhBottomNavMagnifier({
    super.key,
    required this.currentIndex,
    required this.child,
    this.curve = Curves.easeOut,
    this.elevation = 6,
    this.borderRadius,
    this.lensDiameter = 66,
    this.lensBorderWidth = 2,
    this.lensBorderColor = Colors.blueAccent,
    this.lensBorderColorOpacity = 1.0,
    this.lensBackgroundColor = Colors.white,
    this.lensBackgroundColorOpacity = 0.9,
    this.lensAppearDuration = const Duration(milliseconds: 240),
    this.lensDisappearDuration = const Duration(milliseconds: 180),
    this.lensDetectedItemSize = 28,
    this.lensDetectedItemColor,
    this.lensDetectedItemColorOpacity = 1.0,
    this.calloutBubble = false,
  });

  @override
  State<JbhBottomNavMagnifier> createState() => _JbhBottomNavMagnifierState();
}

class _JbhBottomNavMagnifierState extends State<JbhBottomNavMagnifier>
    with SingleTickerProviderStateMixin {
  final GlobalKey _barKey = GlobalKey();

  bool _isLensVisible = false; // whether overlay is in the tree
  late final AnimationController _lensController;
  late CurvedAnimation _lensAnimation;

  Offset _lensLocalPosition = Offset.zero;
  int? _hoveredIndex;

  double _barWidth = 0;
  double _barHeight = 0;

  @override
  void initState() {
    super.initState();
    _lensController = AnimationController(
      vsync: this,
      duration: widget.lensAppearDuration,
      reverseDuration: widget.lensDisappearDuration,
    );
    _rebuildCurvedAnimation();
    _lensController.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.dismissed && mounted) {
        setState(() {
          _isLensVisible = false;
          _hoveredIndex = null;
        });
      }
    });
  }

  @override
  void didUpdateWidget(covariant JbhBottomNavMagnifier oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lensAppearDuration != widget.lensAppearDuration ||
        oldWidget.lensDisappearDuration != widget.lensDisappearDuration) {
      _lensController.duration = widget.lensAppearDuration;
      _lensController.reverseDuration = widget.lensDisappearDuration;
    }
    if (oldWidget.curve != widget.curve) {
      _rebuildCurvedAnimation();
    }
  }

  void _rebuildCurvedAnimation() {
    _lensAnimation = CurvedAnimation(
      parent: _lensController,
      curve: widget.curve,
      reverseCurve: widget.curve,
    );
  }

  @override
  void dispose() {
    _lensController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BottomNavigationBar childBar = widget.child;
    final List<BottomNavigationBarItem> originalItems = childBar.items;

    // Keep bar items as-is (no scaling). Lens is responsible for preview sizing.
    final List<BottomNavigationBarItem> passthroughItems = List.generate(
      originalItems.length,
      (int index) {
        final BottomNavigationBarItem item = originalItems[index];
        return BottomNavigationBarItem(
          icon: item.icon,
          activeIcon: item.activeIcon,
          label: item.label,
          tooltip: item.tooltip,
          backgroundColor: item.backgroundColor,
        );
      },
    );

    final BottomNavigationBar bar = BottomNavigationBar(
      key: _barKey,
      items: passthroughItems,
      currentIndex: widget.currentIndex,
      onTap: childBar.onTap,
      type: childBar.type,
      backgroundColor: childBar.backgroundColor,
      elevation: childBar.elevation,
      iconSize: childBar.iconSize,
      selectedItemColor: childBar.selectedItemColor,
      unselectedItemColor: childBar.unselectedItemColor,
      selectedIconTheme: childBar.selectedIconTheme,
      unselectedIconTheme: childBar.unselectedIconTheme,
      selectedLabelStyle: childBar.selectedLabelStyle,
      unselectedLabelStyle: childBar.unselectedLabelStyle,
      showSelectedLabels: childBar.showSelectedLabels,
      showUnselectedLabels: childBar.showUnselectedLabels,
      mouseCursor: childBar.mouseCursor,
      enableFeedback: childBar.enableFeedback,
      landscapeLayout: childBar.landscapeLayout,
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final RenderBox? rb =
              _barKey.currentContext?.findRenderObject() as RenderBox?;
          if (rb != null) {
            final Size size = rb.size;
            if (size.width != _barWidth || size.height != _barHeight) {
              setState(() {
                _barWidth = size.width;
                _barHeight = size.height;
              });
            }
          }
        });

        return Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            bar,
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onLongPressStart: (LongPressStartDetails details) {
                  final Offset local = _toLocal(details.globalPosition);
                  _activateLensAt(local);
                },
                onLongPressMoveUpdate: (LongPressMoveUpdateDetails details) {
                  final Offset local = _toLocal(details.globalPosition);
                  _moveLensTo(local);
                },
                onLongPressEnd: (LongPressEndDetails details) {
                  _endLensAndTap();
                },
              ),
            ),
            if (_isLensVisible) _buildLensOverlay(originalItems),
          ],
        );
      },
    );
  }

  Offset _toLocal(Offset globalPosition) {
    final RenderBox? rb =
        _barKey.currentContext?.findRenderObject() as RenderBox?;
    if (rb == null) return Offset.zero;
    final Offset local = rb.globalToLocal(globalPosition);
    final double dx = local.dx.clamp(0.0, _barWidth);
    final double dy = local.dy.clamp(0.0, _barHeight);
    return Offset(dx, dy);
  }

  void _activateLensAt(Offset localPos) {
    setState(() {
      _isLensVisible = true;
      _lensLocalPosition = localPos;
      _hoveredIndex = _computeIndexFor(localPos.dx);
    });
    _lensController.forward(from: 0);
  }

  void _moveLensTo(Offset localPos) {
    setState(() {
      _lensLocalPosition = localPos;
      _hoveredIndex = _computeIndexFor(localPos.dx);
    });
  }

  void _endLensAndTap() {
    final int? target = _hoveredIndex;
    _lensController.reverse();
    widget.child.onTap?.call(target ?? 0);
  }

  int? _computeIndexFor(double dx) {
    final BottomNavigationBar childBar = widget.child;
    final int itemCount = childBar.items.length;
    if (itemCount == 0 || _barWidth == 0) return null;
    final double itemWidth = _barWidth / itemCount;
    int index = (dx ~/ itemWidth);
    if (index < 0) index = 0;
    if (index > itemCount - 1) index = itemCount - 1;
    return index;
  }

  Color _withOpacity(Color color, double opacity) {
    final double o = opacity.clamp(0.0, 1.0);
    return color.withAlpha((o * 255).round());
  }

  Widget _buildLensOverlay(List<BottomNavigationBarItem> items) {
    final double d = widget.lensDiameter;
    final int? idx = _hoveredIndex;
    final Widget? hoveredIcon = (idx != null) ? items[idx].activeIcon : null;

    if (widget.calloutBubble) {
      final double tailH = d * 0.22;
      final double left = (_lensLocalPosition.dx - d / 2);
      final double top = (_lensLocalPosition.dy - d - tailH);
      return Positioned(
        left: left,
        top: top,
        width: d,
        height: d + tailH,
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: _lensAnimation,
            builder: (BuildContext context, Widget? child) {
              final double t = _lensAnimation.value;
              final double scale = t;
              final double opacity = t.clamp(0.0, 1.0);
              return Opacity(
                opacity: opacity,
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: _CalloutBubble(
              width: d,
              height: d,
              tailHeight: tailH,
              circularHead: widget.borderRadius == null,
              borderRadius: widget.borderRadius,
              backgroundColor: _withOpacity(
                widget.lensBackgroundColor,
                widget.lensBackgroundColorOpacity,
              ),
              borderColor: _withOpacity(
                widget.lensBorderColor,
                widget.lensBorderColorOpacity,
              ),
              borderWidth: widget.lensBorderWidth,
              elevation: widget.elevation,
              child: Center(
                child: hoveredIcon == null
                    ? const SizedBox.shrink()
                    : IconTheme(
                        data: IconTheme.of(context).copyWith(
                          size: widget.lensDetectedItemSize,
                          color: widget.lensDetectedItemColor?.withAlpha(
                            (widget.lensDetectedItemColorOpacity.clamp(
                                      0.0,
                                      1.0,
                                    ) *
                                    255)
                                .round(),
                          ),
                        ),
                        child: hoveredIcon,
                      ),
              ),
            ),
          ),
        ),
      );
    }

    final double left = (_lensLocalPosition.dx - d / 2);
    final double top = (_lensLocalPosition.dy - d / 2);

    final double blur = widget.elevation > 0 ? widget.elevation * 2 : 0;
    final double spread = widget.elevation > 0 ? widget.elevation * 0.15 : 0;

    final bool isCircular = widget.borderRadius == null;

    return Positioned(
      left: left,
      top: top,
      width: d,
      height: d,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _lensAnimation,
          builder: (BuildContext context, Widget? child) {
            final double t = _lensAnimation.value;
            final double scale = t;
            final double opacity = t.clamp(0.0, 1.0);
            return Opacity(
              opacity: opacity,
              child: Transform.scale(scale: scale, child: child),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: isCircular ? null : widget.borderRadius,
              border: Border.all(
                color: _withOpacity(
                  widget.lensBorderColor,
                  widget.lensBorderColorOpacity,
                ),
                width: widget.lensBorderWidth,
              ),
              boxShadow: widget.elevation > 0
                  ? <BoxShadow>[
                      BoxShadow(
                        color: Colors.black.withAlpha((0.18 * 255).round()),
                        blurRadius: blur,
                        spreadRadius: spread,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : const <BoxShadow>[],
              color: _withOpacity(
                widget.lensBackgroundColor,
                widget.lensBackgroundColorOpacity,
              ),
            ),
            alignment: Alignment.center,
            child: hoveredIcon == null
                ? const SizedBox.shrink()
                : IconTheme(
                    data: IconTheme.of(context).copyWith(
                      size: widget.lensDetectedItemSize,
                      color: widget.lensDetectedItemColor?.withAlpha(
                        (widget.lensDetectedItemColorOpacity.clamp(0.0, 1.0) *
                                255)
                            .round(),
                      ),
                    ),
                    child: hoveredIcon,
                  ),
          ),
        ),
      ),
    );
  }
}

class _CalloutBubble extends StatelessWidget {
  final double width;
  final double height;
  final double tailHeight;
  final bool circularHead;
  final BorderRadius? borderRadius;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final double elevation;
  final Widget child;

  const _CalloutBubble({
    required this.width,
    required this.height,
    required this.tailHeight,
    required this.circularHead,
    required this.borderRadius,
    required this.backgroundColor,
    required this.borderColor,
    required this.borderWidth,
    required this.elevation,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CalloutBubblePainter(
        circularHead: circularHead,
        borderRadius: borderRadius,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        borderWidth: borderWidth,
        elevation: elevation,
        tailHeight: tailHeight,
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: tailHeight * 0.6),
        child: SizedBox(
          width: width,
          height: height + tailHeight,
          child: child,
        ),
      ),
    );
  }
}

class _CalloutBubblePainter extends CustomPainter {
  final bool circularHead;
  final BorderRadius? borderRadius;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final double elevation;
  final double tailHeight;

  _CalloutBubblePainter({
    required this.circularHead,
    required this.borderRadius,
    required this.backgroundColor,
    required this.borderColor,
    required this.borderWidth,
    required this.elevation,
    required this.tailHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double rectHeight = h - tailHeight;

    Path headPath;
    if (circularHead) {
      headPath = Path()..addOval(Rect.fromLTWH(0, 0, w, rectHeight));
    } else {
      final RRect rrect = RRect.fromRectAndCorners(
        Rect.fromLTWH(0, 0, w, rectHeight),
        topLeft: borderRadius?.topLeft ?? Radius.zero,
        topRight: borderRadius?.topRight ?? Radius.zero,
        bottomLeft: borderRadius?.bottomLeft ?? Radius.zero,
        bottomRight: borderRadius?.bottomRight ?? Radius.zero,
      );
      headPath = Path()..addRRect(rrect);
    }

    // Tail path (triangle) at bottom center
    final Path tail = Path()
      ..moveTo(w / 2 - tailHeight * 0.6, rectHeight)
      ..lineTo(w / 2, rectHeight + tailHeight)
      ..lineTo(w / 2 + tailHeight * 0.6, rectHeight)
      ..close();

    final Path bubblePath = Path()
      ..addPath(headPath, Offset.zero)
      ..addPath(tail, Offset.zero);

    // Shadow via blur
    if (elevation > 0) {
      final Paint shadowPaint = Paint()
        ..color = Colors.black.withAlpha((0.18 * 255).round())
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, elevation)
        ..style = PaintingStyle.fill;
      canvas.save();
      canvas.translate(0, 2);
      canvas.drawPath(bubblePath, shadowPaint);
      canvas.restore();
    }

    // Fill
    final Paint fillPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(bubblePath, fillPaint);

    // Border
    if (borderWidth > 0) {
      final Paint strokePaint = Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth;
      canvas.drawPath(bubblePath, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CalloutBubblePainter oldDelegate) {
    return circularHead != oldDelegate.circularHead ||
        borderRadius != oldDelegate.borderRadius ||
        backgroundColor != oldDelegate.backgroundColor ||
        borderColor != oldDelegate.borderColor ||
        borderWidth != oldDelegate.borderWidth ||
        elevation != oldDelegate.elevation ||
        tailHeight != oldDelegate.tailHeight;
  }
}
