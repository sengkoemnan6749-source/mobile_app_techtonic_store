import 'package:flutter/material.dart';

class AppResponsive {
  AppResponsive._();

  static int productColumns(double width) {
    if (width >= 980) return 4;
    if (width >= 580) return 3;
    return 2;
  }

  static double productCardExtent(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.35);
    // 126px photo stage + compact metadata & actions
    return 126.0 + (128.0 * scale);
  }

  static int perkColumns(double width) {
    if (width >= 680) return 4;
    return 2;
  }

  static Widget constrainedBody({
    required Widget child,
    double maxWidth = 1120,
    double? heightFactor = 1.0,
  }) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: heightFactor,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
