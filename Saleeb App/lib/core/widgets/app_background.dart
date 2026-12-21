import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';

class AppBackground extends StatelessWidget {
  const AppBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppColors.screenGradient),
      child: SizedBox.expand(child: child),
    );
  }
}
