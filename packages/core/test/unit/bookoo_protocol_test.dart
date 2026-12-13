import 'package:cat_calories_core/features/scale/domain/bookoo_protocol.dart';
import 'package:test/test.dart';

List<int> hex(String frame) =>
    frame.split(' ').map((b) => int.parse(b, radix: 16)).toList();

// Frames recorded from a real Themis Mini (see add-themis-mini-scale design.md).
final empty = hex('03 0B 00 00 00 01 2B 00 00 00 2B 00 00 3C 00 96 01 00 00 A2');
final placed = hex('03 0B 00 00 00 01 2B 00 0F 64 2B 00 01 3C 00 96 01 00 00 C8');
final removed = hex('03 0B 00 00 00 01 2B 00 00 00 2B 00 03 3C 00 96 01 00 00 A1');
final placedAgain = hex('03 0B 00 00 00 01 2B 00 0F 64 2B 00 02 3C 00 96 01 00 00 CB');
final afterTare = hex('03 0B 00 00 00 01 2B 00 00 00 2B 00 01 3C 00 96 01 00 00 A3');
final negative = hex('03 0B 00 00 00 01 2D 00 05 D2 2D 00 02 3C 00 96 01 00 00 77');

List<int> withChecksum(List<int> frame) {
  final copy = [...frame];
  var checksum = 0;
  for (var i = 0; i < copy.length - 1; i++) {
    checksum ^= copy[i];
  }
  copy[copy.length - 1] = checksum;
  return copy;
}

void main() {
  group('parseBookooFrame on recorded frames', () {
    test('zero readings', () {
      expect(parseBookooFrame(empty), 0.0);
      expect(parseBookooFrame(removed), 0.0);
      expect(parseBookooFrame(afterTare), 0.0);
    });

    test('positive weight', () {
      expect(parseBookooFrame(placed), closeTo(39.40, 1e-9));
      expect(parseBookooFrame(placedAgain), closeTo(39.40, 1e-9));
    });

    test('negative weight', () {
      expect(parseBookooFrame(negative), closeTo(-14.90, 1e-9));
    });
  });

  group('parseBookooFrame spec scenarios', () {
    test('raw weight 18240 with a positive sign is 182.4 g', () {
      final frame = [...empty];
      frame[7] = 0x00;
      frame[8] = 0x47;
      frame[9] = 0x40;
      expect(parseBookooFrame(withChecksum(frame)), closeTo(182.4, 1e-9));
    });

    test('raw weight 1230 with a negative sign is -12.3 g', () {
      final frame = [...empty];
      frame[6] = 0x2D;
      frame[8] = 0x04;
      frame[9] = 0xCE;
      expect(parseBookooFrame(withChecksum(frame)), closeTo(-12.3, 1e-9));
    });

    test('bad checksum is ignored', () {
      final frame = [...placed];
      frame[19] ^= 0xFF;
      expect(parseBookooFrame(frame), isNull);
    });

    test('other frame type is ignored', () {
      final frame = [...placed];
      frame[1] = 0x0A;
      expect(parseBookooFrame(withChecksum(frame)), isNull);
    });

    test('other product is ignored', () {
      final frame = [...placed];
      frame[0] = 0x02;
      expect(parseBookooFrame(withChecksum(frame)), isNull);
    });

    test('wrong length is ignored', () {
      expect(parseBookooFrame(placed.sublist(0, 19)), isNull);
      expect(parseBookooFrame([...placed, 0]), isNull);
    });
  });

  test('tare command', () {
    expect(bookooTareCommand, [0x03, 0x0A, 0x01, 0x00, 0x00, 0x08]);
  });
}
