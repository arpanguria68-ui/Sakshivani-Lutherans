import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakshi_vani/services/tinyasr_stt_service.dart';

Uint8List _buildWav({
  required int audioFormat,
  required int bitsPerSample,
  required List<int> payload,
  int channels = 1,
  int sampleRate = 16000,
}) {
  final int dataSize = payload.length;
  final int byteRate = sampleRate * channels * (bitsPerSample ~/ 8);
  final int blockAlign = channels * (bitsPerSample ~/ 8);
  final ByteData bd = ByteData(44 + dataSize);
  void writeAscii(int offset, String s) {
    for (int i = 0; i < s.length; i++) {
      bd.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  writeAscii(0, 'RIFF');
  bd.setUint32(4, 36 + dataSize, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  bd.setUint32(16, 16, Endian.little);
  bd.setUint16(20, audioFormat, Endian.little);
  bd.setUint16(22, channels, Endian.little);
  bd.setUint32(24, sampleRate, Endian.little);
  bd.setUint32(28, byteRate, Endian.little);
  bd.setUint16(32, blockAlign, Endian.little);
  bd.setUint16(34, bitsPerSample, Endian.little);
  writeAscii(36, 'data');
  bd.setUint32(40, dataSize, Endian.little);
  for (int i = 0; i < dataSize; i++) {
    bd.setUint8(44 + i, payload[i]);
  }
  return bd.buffer.asUint8List();
}

void main() {
  test('decodes 16-bit PCM mono WAV to normalized float32', () {
    final ByteData samples = ByteData(6)
      ..setInt16(0, 0, Endian.little)
      ..setInt16(2, 16384, Endian.little)
      ..setInt16(4, -32768, Endian.little);
    final Uint8List wav = _buildWav(
      audioFormat: 1,
      bitsPerSample: 16,
      payload: samples.buffer.asUint8List(),
    );

    final Float32List out = TinyAsrSttService.decodeWavToFloat32(wav);
    expect(out.length, 3);
    expect(out[0], closeTo(0.0, 1e-5));
    expect(out[1], closeTo(0.5, 1e-5));
    expect(out[2], closeTo(-1.0, 1e-5));
  });

  test('decodes 32-bit float WAV and clamps out-of-range samples', () {
    final ByteData samples = ByteData(12)
      ..setFloat32(0, -1.5, Endian.little)
      ..setFloat32(4, 0.25, Endian.little)
      ..setFloat32(8, 2.0, Endian.little);
    final Uint8List wav = _buildWav(
      audioFormat: 3,
      bitsPerSample: 32,
      payload: samples.buffer.asUint8List(),
    );

    final Float32List out = TinyAsrSttService.decodeWavToFloat32(wav);
    expect(out.length, 3);
    expect(out[0], -1.0);
    expect(out[1], closeTo(0.25, 1e-5));
    expect(out[2], 1.0);
  });

  test('returns empty buffer for truncated or unsupported bit depths', () {
    expect(TinyAsrSttService.decodeWavToFloat32(Uint8List(10)), isEmpty);

    final Uint8List wav24 = _buildWav(
      audioFormat: 1,
      bitsPerSample: 24,
      payload: List<int>.filled(9, 0),
    );
    expect(TinyAsrSttService.decodeWavToFloat32(wav24), isEmpty);
  });

  test('exposes expected metadata and reports unavailable native runtime off-Android', () {
    final TinyAsrSttService svc = TinyAsrSttService();
    expect(TinyAsrSttService.downloadSizeLabel, '~68 MB');
    expect(TinyAsrSttService.defaultContextHint, contains('साक्षी वाणी'));
    expect(TinyAsrSttService.defaultContextHint, contains('Sakshi Vani'));
    expect(svc.isNativeRuntimeAvailable(), isFalse);
  });

  test('TinyAsrTranscript and TinyAsrWord hold expected fields', () {
    const TinyAsrTranscript transcript = TinyAsrTranscript(
      text: 'Psalm 23',
      language: 'en',
      detectedConfidence: 0.94,
      words: <TinyAsrWord>[
        TinyAsrWord(text: 'Psalm', start: 0.1, end: 0.5),
        TinyAsrWord(text: '23', start: 0.55, end: 0.9),
      ],
    );
    expect(transcript.language, 'en');
    expect(transcript.words.length, 2);
    expect(transcript.detectedConfidence, 0.94);
  });
}
