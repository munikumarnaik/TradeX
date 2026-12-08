import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_theme.dart';
import 'gradient_button.dart';
import 'loop_builder.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LoopBuilder(
              duration: const Duration(seconds: 3),
              reverse: true,
              builder: (context, t) => Transform.translate(
                offset: Offset(0, -6 * Curves.easeInOut.transform(t)),
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      AppColors.accent.withValues(alpha: 0.35),
                      AppColors.accent.withValues(alpha: 0.05),
                    ]),
                    border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
                  ),
                  child: Icon(icon, size: 42, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, height: 1.45),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 28),
              SizedBox(
                width: 210,
                child: GradientButton(
                  label: actionLabel!,
                  height: 52,
                  onPressed: onAction,
                ),
              ),
            ],
          ],
        ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.08, curve: Curves.easeOutCubic),
      ),
    );
  }
}
