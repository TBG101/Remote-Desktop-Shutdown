import 'dart:typed_data';

import 'package:msgpack_dart/msgpack_dart.dart';

enum Command {
  shutdown(0x01),
  shutdownAll(0x02),
  mouseMove(0x03),
  mouseClick(0x04),
  mouseScroll(0x05),
  volume(0x06),
  media(0x07),
  reboot(0x08),
  keyText(0x09),
  keyEvent(0x0A);

  const Command(this.id);

  final int id;
}

enum MouseButton {
  left(0x00),
  right(0x01),
  middle(0x02);

  const MouseButton(this.id);

  final int id;
}

enum ClickAction {
  click(0x00),
  press(0x01),
  release(0x02);

  const ClickAction(this.id);

  final int id;
}

enum VolumeAction {
  mute(0x00),
  down(0x01),
  up(0x02);

  const VolumeAction(this.id);

  final int id;
}

enum MediaAction {
  stop(0x00),
  play(0x01),
  next(0x02),
  previous(0x03);

  const MediaAction(this.id);

  final int id;
}

enum KeyModifier {
  ctrl(0x00),
  alt(0x01),
  shift(0x02),
  meta(0x03);

  const KeyModifier(this.id);

  final int id;
}

enum RemoteKey {
  backspace(0x00),
  returnKey(0x01),
  escape(0x02),
  tab(0x03),
  delete(0x04),
  space(0x05),
  left(0x06),
  right(0x07),
  up(0x08),
  down(0x09),
  home(0x0A),
  end(0x0B),
  pageUp(0x0C),
  pageDown(0x0D),
  capsLock(0x0E),
  f1(0x10),
  f2(0x11),
  f3(0x12),
  f4(0x13),
  f5(0x14),
  f6(0x15),
  f7(0x16),
  f8(0x17),
  f9(0x18),
  f10(0x19),
  f11(0x1A),
  f12(0x1B),
  meta(0x20),
  control(0x21),
  alt(0x22),
  shift(0x23),
  char(0xFE);

  const RemoteKey(this.id);

  final int id;
}

class Protocol {
  static Uint8List encode(
    Command command, [
    Map<String, dynamic> payload = const {},
  ]) {
    final encodedPayload = serialize(payload);

    return Uint8List(1 + encodedPayload.length)
      ..[0] = command.id
      ..setRange(1, 1 + encodedPayload.length, encodedPayload);
  }

  static Map<String, dynamic> mouseMove(int dx, int dy) => {
        'dx': dx,
        'dy': dy,
      };

  static Map<String, dynamic> mouseClick(
    MouseButton button,
    ClickAction action,
  ) =>
      {
        'button': button.id,
        'action': action.id,
      };

  static Map<String, dynamic> mouseScroll({
    required int amount,
    required int axis,
  }) =>
      {
        'amount': amount,
        'axis': axis,
      };

  static Map<String, dynamic> volume(VolumeAction action) => {
        'action': action.id,
      };

  static Map<String, dynamic> media(MediaAction action) => {
        'action': action.id,
      };

  // NOTE (UDP trade-off): Keyboard packets are sent over connectionless UDP, so
  // fast typing bursts can drop or reorder packets under packet loss. Sending
  // modifiers atomically in `keyEvent` prevents stuck modifier keys if a
  // separate release packet were ever lost.
  static Map<String, dynamic> keyText(String text) => {
        'text': text,
      };

  static Map<String, dynamic> keyEvent(
    RemoteKey key, {
    ClickAction action = ClickAction.click,
    List<KeyModifier> modifiers = const [],
    String? char,
  }) =>
      {
        'key': key.id,
        'action': action.id,
        if (modifiers.isNotEmpty)
          'modifiers': modifiers.map((m) => m.id).toList(),
        if (char != null) 'char': char,
      };
}
