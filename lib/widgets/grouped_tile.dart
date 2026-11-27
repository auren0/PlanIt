import 'package:flutter/material.dart';

BorderRadius getGroupedBorderRadius(
  int index,
  int totalCount, {
  double radius = 12.0,
}) {
  if (totalCount <= 1) {
    return BorderRadius.circular(radius);
  }
  if (index == 0) {
    return BorderRadius.vertical(top: Radius.circular(radius));
  }
  if (index == totalCount - 1) {
    return BorderRadius.vertical(bottom: Radius.circular(radius));
  }
  return BorderRadius.zero;
}

class GroupedTile extends StatelessWidget {
  final int index;
  final int totalCount;
  final Widget child;
  final Color? color;
  final double radius;

  const GroupedTile({
    super.key,
    required this.index,
    required this.totalCount,
    required this.child,
    this.color,
    this.radius = 12.0,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = getGroupedBorderRadius(
      index,
      totalCount,
      radius: radius,
    );

    return Material(
      color: color ?? Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: BorderSide(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
          width: 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
