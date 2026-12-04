import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:remote_shutdown_desktop/core/model/r_desk_host.dart';
import 'package:remote_shutdown_desktop/core/network/protocol.dart';
import 'package:remote_shutdown_desktop/core/network/remote_client.dart';
import 'package:remote_shutdown_desktop/core/network/transfer_service.dart';
import 'package:remote_shutdown_desktop/core/theme/app_colors.dart';
import 'package:remote_shutdown_desktop/screens/mouse/widgets/keyboard_accessory_bar.dart';
import 'package:remote_shutdown_desktop/screens/mouse/widgets/media_control_bar.dart';
import 'package:remote_shutdown_desktop/screens/mouse/widgets/mouse_actions_bar.dart';
import 'package:remote_shutdown_desktop/screens/mouse/widgets/mouse_header.dart';
import 'package:remote_shutdown_desktop/screens/mouse/widgets/scroll_strip.dart';
import 'package:remote_shutdown_desktop/screens/mouse/widgets/touchpad.dart';
import 'package:remote_shutdown_desktop/screens/mouse/widgets/transfer_progress_dialog.dart';

class MouseScreen extends StatefulWidget {
  final RdeskHost host;

  const MouseScreen({super.key, required this.host});

  @override
  State<MouseScreen> createState() => _MouseScreenState();
}

class _MouseScreenState extends State<MouseScreen> {
  static const double _pointerSensitivity = 1.4;
  static const double _scrollSensitivity = 1.0;
  static const String _sentinel = '\u200B';

  late final RemoteClient remoteClient;
  late final TransferService transferService;
  late final TextEditingController _keyboardController;
  late final FocusNode _keyboardFocusNode;

  bool _keyboardOpen = false;
  final Set<KeyModifier> _activeModifiers = {};

  // Fractional movement is accumulated so slow, small drags are not lost
  // to rounding.
  double _moveRemX = 0;
  double _moveRemY = 0;
  double _scrollRemY = 0;
  double _scrollRemX = 0;

  @override
  void initState() {
    super.initState();
    remoteClient = RemoteClient(host: widget.host.address);
    remoteClient.connect();
    transferService = TransferService();
    _keyboardController = TextEditingController(text: _sentinel);
    _keyboardFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _keyboardController.dispose();
    _keyboardFocusNode.dispose();
    transferService.dispose();
    remoteClient.dispose();
    super.dispose();
  }

  void _send(Command command, [Map<String, dynamic> payload = const {}]) {
    try {
      remoteClient.send(command, payload);
    } catch (e) {
      debugPrint('Failed to send command: $e');
    }
  }

  void _sendMedia(MediaAction action) {
    HapticFeedback.selectionClick();
    _send(Command.media, Protocol.media(action));
  }

  void _sendVolume(VolumeAction action) {
    HapticFeedback.selectionClick();
    _send(Command.volume, Protocol.volume(action));
  }

  void _resetKeyboardSentinel() {
    _keyboardController.value = const TextEditingValue(
      text: _sentinel,
      selection: TextSelection.collapsed(offset: 1),
    );
  }

  void _toggleKeyboard() {
    HapticFeedback.selectionClick();
    setState(() {
      _keyboardOpen = !_keyboardOpen;
      if (!_keyboardOpen) {
        _activeModifiers.clear();
      }
    });

    if (_keyboardOpen) {
      _resetKeyboardSentinel();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _keyboardFocusNode.requestFocus();
        SystemChannels.textInput.invokeMethod<void>('TextInput.show');
      });
    } else {
      _keyboardFocusNode.unfocus();
    }
  }

  void _toggleModifier(KeyModifier modifier) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_activeModifiers.contains(modifier)) {
        _activeModifiers.remove(modifier);
      } else {
        _activeModifiers.add(modifier);
      }
    });
  }

  void _sendSpecialKey(RemoteKey key) {
    HapticFeedback.selectionClick();
    final modifiers = _activeModifiers.toList();
    _send(
      Command.keyEvent,
      Protocol.keyEvent(key, modifiers: modifiers),
    );
    if (_activeModifiers.isNotEmpty) {
      setState(_activeModifiers.clear);
    }
  }

  void _onKeyboardTextChanged(String value) {
    if (value.isEmpty) {
      _sendSpecialKey(RemoteKey.backspace);
      _resetKeyboardSentinel();
      return;
    }

    final typed = value.startsWith(_sentinel)
        ? value.substring(1)
        : value.replaceAll(_sentinel, '');

    if (typed.isEmpty) {
      _resetKeyboardSentinel();
      return;
    }

    if (_activeModifiers.isNotEmpty && typed.runes.length == 1) {
      final modifiers = _activeModifiers.toList();
      _send(
        Command.keyEvent,
        Protocol.keyEvent(
          RemoteKey.char,
          char: typed,
          modifiers: modifiers,
        ),
      );
      setState(_activeModifiers.clear);
    } else {
      final parts = typed.split('\n');
      for (var i = 0; i < parts.length; i++) {
        if (parts[i].isNotEmpty) {
          _send(Command.keyText, Protocol.keyText(parts[i]));
        }
        if (i < parts.length - 1) {
          _send(Command.keyEvent, Protocol.keyEvent(RemoteKey.returnKey));
        }
      }
    }

    _resetKeyboardSentinel();
  }

  Future<void> _sendFiles() async {
    HapticFeedback.selectionClick();
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result == null || result.files.isEmpty || !mounted) return;

    final files = result.files;
    final totalBytes = files.fold<int>(0, (sum, f) => sum + f.size);
    final progressNotifier = ValueNotifier<TransferProgress>(
      TransferProgress(
        status: TransferStatus.preparing,
        totalFiles: files.length,
        completedFiles: 0,
        currentFileName: files.first.name,
        bytesSent: 0,
        totalBytes: totalBytes,
      ),
    );

    unawaited(
      transferService.sendFiles(
        host: widget.host,
        files: files,
        onProgress: (p) {
          if (mounted) progressNotifier.value = p;
        },
      ),
    );

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => TransferProgressDialog(
        progressNotifier: progressNotifier,
        onCancel: () {
          transferService.cancel();
        },
      ),
    );

    progressNotifier.dispose();
  }

  Future<void> _confirmShutdown() async {
    HapticFeedback.mediumImpact();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.power_settings_new_rounded, size: 32),
        title: const Text('Shut down PC?'),
        content: Text(
          '${widget.host.address} will be turned off.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.textPrimary,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Shut down'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _send(Command.shutdown);
    }
  }

  Future<void> _confirmReboot() async {
    HapticFeedback.mediumImpact();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.restart_alt_rounded, size: 32),
        title: const Text('Reboot PC?'),
        content: Text(
          '${widget.host.address} will be restarted.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.warning,
              foregroundColor: AppColors.background,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reboot'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _send(Command.reboot);
    }
  }

  void _onTouchpadMove(DragUpdateDetails details) {
    _moveRemX += details.delta.dx * _pointerSensitivity;
    _moveRemY += details.delta.dy * _pointerSensitivity;

    final dx = _moveRemX.truncate();
    final dy = _moveRemY.truncate();

    if (dx != 0 || dy != 0) {
      _moveRemX -= dx;
      _moveRemY -= dy;
      _send(Command.mouseMove, Protocol.mouseMove(dx, dy));
    }
  }

  void _onScrollVertical(DragUpdateDetails details) {
    _scrollRemY += details.delta.dy * _scrollSensitivity;
    final amount = _scrollRemY.truncate();
    if (amount != 0) {
      _scrollRemY -= amount;
      _send(
        Command.mouseScroll,
        Protocol.mouseScroll(amount: -amount, axis: 1),
      );
    }
  }

  void _onScrollHorizontal(DragUpdateDetails details) {
    _scrollRemX += details.delta.dx * _scrollSensitivity;
    final amount = _scrollRemX.truncate();
    if (amount != 0) {
      _scrollRemX -= amount;
      _send(
        Command.mouseScroll,
        Protocol.mouseScroll(amount: amount, axis: 0),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Column(
              children: [
                MouseHeader(
                  address: widget.host.address,
                  onBack: () => Navigator.pop(context),
                  onToggleKeyboard: _toggleKeyboard,
                  keyboardOpen: _keyboardOpen,
                  onSendFiles: widget.host.transferPort != null
                      ? _sendFiles
                      : null,
                  onReboot: _confirmReboot,
                  onShutdown: _confirmShutdown,
                ),
                const SizedBox(height: 10),
                MediaControlBar(
                  onMedia: _sendMedia,
                  onVolume: _sendVolume,
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Touchpad(
                          onPanUpdate: _onTouchpadMove,
                          onPanEnd: (_) {
                            _moveRemX = 0;
                            _moveRemY = 0;
                          },
                          // Tap on the pad = left click
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _send(
                              Command.mouseClick,
                              Protocol.mouseClick(
                                MouseButton.left,
                                ClickAction.click,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 1,
                        child: ScrollStrip(
                          onVerticalDragUpdate: _onScrollVertical,
                          onVerticalDragEnd: (_) => _scrollRemY = 0,
                          onHorizontalDragUpdate: _onScrollHorizontal,
                          onHorizontalDragEnd: (_) => _scrollRemX = 0,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (_keyboardOpen) ...[
                  SizedBox(
                    width: 1,
                    height: 1,
                    child: Opacity(
                      opacity: 0,
                      child: TextField(
                        controller: _keyboardController,
                        focusNode: _keyboardFocusNode,
                        autocorrect: false,
                        enableSuggestions: true,
                        textInputAction: TextInputAction.send,
                        onChanged: _onKeyboardTextChanged,
                        onSubmitted: (_) {
                          _sendSpecialKey(RemoteKey.returnKey);
                          _resetKeyboardSentinel();
                          _keyboardFocusNode.requestFocus();
                        },
                      ),
                    ),
                  ),
                  KeyboardAccessoryBar(
                    activeModifiers: _activeModifiers,
                    onToggleModifier: _toggleModifier,
                    onKey: _sendSpecialKey,
                    onClose: _toggleKeyboard,
                  ),
                ] else
                  MouseActionsBar(
                  onLeftDown: () {
                    HapticFeedback.lightImpact();
                    _send(
                      Command.mouseClick,
                      Protocol.mouseClick(MouseButton.left, ClickAction.press),
                    );
                  },
                  onLeftUp: () => _send(
                    Command.mouseClick,
                    Protocol.mouseClick(
                      MouseButton.left,
                      ClickAction.release,
                    ),
                  ),
                  onMiddle: () {
                    HapticFeedback.lightImpact();
                    _send(
                      Command.mouseClick,
                      Protocol.mouseClick(
                        MouseButton.middle,
                        ClickAction.click,
                      ),
                    );
                  },
                  onRight: () {
                    HapticFeedback.lightImpact();
                    _send(
                      Command.mouseClick,
                      Protocol.mouseClick(MouseButton.right, ClickAction.click),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
