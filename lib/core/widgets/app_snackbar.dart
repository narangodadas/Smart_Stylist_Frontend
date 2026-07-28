import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class AppSnackbar {
  AppSnackbar._();

  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
    bool isWarning = false,
    bool atTop = false,
    Duration? duration,
  }) {
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();

    final backgroundColor = isError
        ? AppColors.error
        : isWarning
            ? AppColors.warning
            : AppColors.notification;

    final contentColor = isWarning ? AppColors.textPrimary : AppColors.textOnPrimary;

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: contentColor,
          ),
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        margin: atTop
            ? EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 16,
                left: 16,
                right: 16,
                bottom: 0,
              )
            : const EdgeInsets.all(12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: duration ??
            Duration(seconds: isWarning ? 4 : 2),
        elevation: 4,
      ),
    );
  }
}
