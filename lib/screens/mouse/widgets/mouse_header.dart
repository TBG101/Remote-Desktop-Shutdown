import 'package:flutter/material.dart';
import 'package:remote_shutdown_desktop/core/theme/app_colors.dart';
import 'package:remote_shutdown_desktop/screens/mouse/widgets/round_icon_button.dart';

/// Back button, connected host label, reboot and shutdown actions.
class MouseHeader extends StatelessWidget {
  const MouseHeader({
    super.key,
    required this.address,
    required this.onBack,
    this.onSendFiles,
    this.onToggleKeyboard,
    this.keyboardOpen = false,
    required this.onReboot,
    required this.onShutdown,
  });

  final String address;
  final VoidCallback onBack;
  final VoidCallback? onSendFiles;
  final VoidCallback? onToggleKeyboard;
  final bool keyboardOpen;
  final VoidCallback onReboot;
  final VoidCallback onShutdown;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        RoundIconButton(
          icon: Icons.arrow_back_ios_new_rounded,
          onPressed: onBack,
          tooltip: 'Back',
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  address,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (onToggleKeyboard != null) ...[
          const SizedBox(width: 8),
          RoundIconButton(
            icon: keyboardOpen
                ? Icons.keyboard_hide_rounded
                : Icons.keyboard_rounded,
            onPressed: onToggleKeyboard!,
            tooltip: keyboardOpen ? 'Hide keyboard' : 'Show keyboard',
            foreground: keyboardOpen ? AppColors.success : AppColors.textPrimary,
            background: keyboardOpen
                ? AppColors.success.withValues(alpha: 0.14)
                : AppColors.surfaceHigh,
          ),
        ],
        if (onSendFiles != null) ...[
          const SizedBox(width: 8),
          RoundIconButton(
            icon: Icons.upload_file_rounded,
            onPressed: onSendFiles!,
            tooltip: 'Send files',
            foreground: AppColors.textPrimary,
            background: AppColors.surfaceHigh,
          ),
        ],
        const SizedBox(width: 8),
        RoundIconButton(
          icon: Icons.restart_alt_rounded,
          onPressed: onReboot,
          tooltip: 'Reboot',
          foreground: AppColors.warning,
          background: AppColors.warning.withValues(alpha: 0.14),
        ),
        const SizedBox(width: 8),
        RoundIconButton(
          icon: Icons.power_settings_new_rounded,
          onPressed: onShutdown,
          tooltip: 'Shut down',
          foreground: AppColors.danger,
          background: AppColors.danger.withValues(alpha: 0.14),
        ),
      ],
    );
  }
}
