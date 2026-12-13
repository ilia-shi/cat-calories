const String bookooServiceUuid = '00000ffe-0000-1000-8000-00805f9b34fb';
const String bookooWeightCharacteristicUuid = '0000ff11-0000-1000-8000-00805f9b34fb';
const String bookooCommandCharacteristicUuid = '0000ff12-0000-1000-8000-00805f9b34fb';

const String bookooNamePrefix = 'BOOKOO';

const List<int> bookooTareCommand = [0x03, 0x0A, 0x01, 0x00, 0x00, 0x08];

const int _frameLength = 20;
const int _productByte = 0x03;
const int _weightTypeByte = 0x0B;
const int _minusSign = 0x2D;

/// Returns the signed weight in grams, or null when [bytes] is not a valid
/// weight frame — a corrupt packet must never become a weight.
double? parseBookooFrame(List<int> bytes) {
  if (bytes.length != _frameLength) {
    return null;
  }
  if (bytes[0] != _productByte || bytes[1] != _weightTypeByte) {
    return null;
  }

  var checksum = 0;
  for (var i = 0; i < _frameLength - 1; i++) {
    checksum ^= bytes[i];
  }
  if (checksum != bytes[_frameLength - 1]) {
    return null;
  }

  final raw = (bytes[7] << 16) | (bytes[8] << 8) | bytes[9];
  final grams = raw / 100;
  return bytes[6] == _minusSign ? -grams : grams;
}
