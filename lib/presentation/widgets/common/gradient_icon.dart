import 'package:flutter/material.dart';

/// Icon that renders with a gradient fill using ShaderMask
class GradientIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Gradient gradient;

  const GradientIcon({
    super.key,
    required this.icon,
    required this.gradient,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => gradient.createShader(
        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
      ),
      child: Icon(icon, size: size, color: Colors.white),
    );
  }
}

/// A rounded container with gradient background holding an icon
class GradientIconBox extends StatelessWidget {
  final IconData icon;
  final double iconSize;
  final double boxSize;
  final Gradient gradient;
  final double borderRadius;
  final List<BoxShadow>? shadows;

  const GradientIconBox({
    super.key,
    required this.icon,
    required this.gradient,
    this.iconSize = 22,
    this.boxSize = 44,
    this.borderRadius = 12,
    this.shadows,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: shadows,
      ),
      child: Icon(icon, size: iconSize, color: Colors.white),
    );
  }
}
