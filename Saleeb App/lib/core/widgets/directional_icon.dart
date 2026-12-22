import 'package:flutter/material.dart';

/// An icon whose horizontal meaning follows the reading direction.
///
/// Pass the icon as it points in LTR: back/left/chevron-left or
/// forward/right/chevron-right. In RTL it is mirrored explicitly, while the
/// inner Icon is forced to LTR so Material's own text-direction mirroring does
/// not flip it a second time.
class DirectionalIcon extends StatelessWidget {
  const DirectionalIcon(
    this.icon, {
    this.size,
    this.color,
    this.semanticLabel,
    super.key,
  });

  final IconData icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Transform.scale(
      scaleX: isRtl ? -1 : 1,
      child: Icon(
        icon,
        size: size,
        color: color,
        semanticLabel: semanticLabel,
        textDirection: TextDirection.ltr,
      ),
    );
  }
}
