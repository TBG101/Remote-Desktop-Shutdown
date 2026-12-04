import 'package:flutter/material.dart';
import 'package:remote_shutdown_desktop/core/network/protocol.dart';
import 'package:remote_shutdown_desktop/core/theme/app_colors.dart';

/// Compact PC modifier and special-key bar docked above the OS keyboard.
class KeyboardAccessoryBar extends StatefulWidget {
  const KeyboardAccessoryBar({
    super.key,
    required this.activeModifiers,
    required this.onToggleModifier,
    required this.onKey,
    required this.onClose,
  });

  final Set<KeyModifier> activeModifiers;
  final ValueChanged<KeyModifier> onToggleModifier;
  final ValueChanged<RemoteKey> onKey;
  final VoidCallback onClose;

  @override
  State<KeyboardAccessoryBar> createState() => _KeyboardAccessoryBarState();
}

class _KeyboardAccessoryBarState extends State<KeyboardAccessoryBar> {
  bool _showFnRow = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_showFnRow) ...[
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _KeyChip(label: 'F1', onTap: () => widget.onKey(RemoteKey.f1)),
                  _KeyChip(label: 'F2', onTap: () => widget.onKey(RemoteKey.f2)),
                  _KeyChip(label: 'F3', onTap: () => widget.onKey(RemoteKey.f3)),
                  _KeyChip(label: 'F4', onTap: () => widget.onKey(RemoteKey.f4)),
                  _KeyChip(label: 'F5', onTap: () => widget.onKey(RemoteKey.f5)),
                  _KeyChip(label: 'F6', onTap: () => widget.onKey(RemoteKey.f6)),
                  _KeyChip(label: 'F7', onTap: () => widget.onKey(RemoteKey.f7)),
                  _KeyChip(label: 'F8', onTap: () => widget.onKey(RemoteKey.f8)),
                  _KeyChip(label: 'F9', onTap: () => widget.onKey(RemoteKey.f9)),
                  _KeyChip(
                    label: 'F10',
                    onTap: () => widget.onKey(RemoteKey.f10),
                  ),
                  _KeyChip(
                    label: 'F11',
                    onTap: () => widget.onKey(RemoteKey.f11),
                  ),
                  _KeyChip(
                    label: 'F12',
                    onTap: () => widget.onKey(RemoteKey.f12),
                  ),
                  _KeyChip(
                    label: 'Home',
                    onTap: () => widget.onKey(RemoteKey.home),
                  ),
                  _KeyChip(
                    label: 'End',
                    onTap: () => widget.onKey(RemoteKey.end),
                  ),
                  _KeyChip(
                    label: 'PgUp',
                    onTap: () => widget.onKey(RemoteKey.pageUp),
                  ),
                  _KeyChip(
                    label: 'PgDn',
                    onTap: () => widget.onKey(RemoteKey.pageDown),
                  ),
                  _KeyChip(
                    label: 'Caps',
                    onTap: () => widget.onKey(RemoteKey.capsLock),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _KeyChip(
                  label: 'Esc',
                  onTap: () => widget.onKey(RemoteKey.escape),
                ),
                _KeyChip(
                  label: 'Tab',
                  onTap: () => widget.onKey(RemoteKey.tab),
                ),
                _ModifierChip(
                  label: 'Ctrl',
                  active: widget.activeModifiers.contains(KeyModifier.ctrl),
                  onTap: () => widget.onToggleModifier(KeyModifier.ctrl),
                ),
                _ModifierChip(
                  label: 'Alt',
                  active: widget.activeModifiers.contains(KeyModifier.alt),
                  onTap: () => widget.onToggleModifier(KeyModifier.alt),
                ),
                _ModifierChip(
                  label: 'Shift',
                  active: widget.activeModifiers.contains(KeyModifier.shift),
                  onTap: () => widget.onToggleModifier(KeyModifier.shift),
                ),
                _ModifierChip(
                  label: 'Win',
                  active: widget.activeModifiers.contains(KeyModifier.meta),
                  onTap: () => widget.onToggleModifier(KeyModifier.meta),
                ),
                _KeyChip(
                  label: 'Del',
                  onTap: () => widget.onKey(RemoteKey.delete),
                ),
                _KeyChip(
                  icon: Icons.keyboard_arrow_left_rounded,
                  onTap: () => widget.onKey(RemoteKey.left),
                ),
                _KeyChip(
                  icon: Icons.keyboard_arrow_up_rounded,
                  onTap: () => widget.onKey(RemoteKey.up),
                ),
                _KeyChip(
                  icon: Icons.keyboard_arrow_down_rounded,
                  onTap: () => widget.onKey(RemoteKey.down),
                ),
                _KeyChip(
                  icon: Icons.keyboard_arrow_right_rounded,
                  onTap: () => widget.onKey(RemoteKey.right),
                ),
                _ModifierChip(
                  label: 'Fn',
                  active: _showFnRow,
                  onTap: () => setState(() => _showFnRow = !_showFnRow),
                ),
                _KeyChip(
                  icon: Icons.keyboard_hide_rounded,
                  onTap: widget.onClose,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyChip extends StatelessWidget {
  const _KeyChip({
    this.label,
    this.icon,
    required this.onTap,
  });

  final String? label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 38),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: icon != null
                ? Icon(icon, size: 18, color: AppColors.textPrimary)
                : Text(
                    label!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ModifierChip extends StatelessWidget {
  const _ModifierChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        color: active
            ? AppColors.success.withValues(alpha: 0.2)
            : AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 42),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: active
                    ? AppColors.success.withValues(alpha: 0.7)
                    : AppColors.borderSubtle,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? AppColors.success : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
