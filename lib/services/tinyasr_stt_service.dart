import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// A single recognized word with exact start/end timestamps in seconds.
class TinyAsrWord {
  const TinyAsrWord({
    required this.text,
    required this.start,
    required this.end,
  });

  final String text;
  final double start;
  final double end;
}

/// Full structured transcription returned by [TinyAsrSttService.transcribeDetailed].
class TinyAsrTranscript {
  const TinyAsrTranscript({
    required this.text,
    required this.language,
    required this.words,
    this.detectedConfidence = 1.0,
  });

  final String text;
  final String language;
  final List<TinyAsrWord> words;
  final double detectedConfidence;
}

/// On-device Hindi / English speech-to-text powered by **TelegramMessenger/TinyASR**
/// (Apache-2.0, quantized INT4 Zipformer, ~30–32 MiB per language pack) plus
/// **Silero VAD** and **tinylid** automatic spoken language ID.
///
/// Native library (`libtinyasr.so`, compiled for both `arm64-v8a` phones and
/// `x86_64` Android emulators) is bundled in `android/app/src/main/jniLibs/`.
/// Model packs are downloaded on demand into the app documents directory and
/// never bundled in the APK/AAB.
class TinyAsrSttService {
  static const String _baseUrl =
      'https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models';
  static const String _subDir = 'tinyasr';

  static const List<({String gzName, String fileName, int minBytes})> _assets =
      <({String gzName, String fileName, int minBytes})>[
    (
      gzName: 'hi-mr-ur.tzf.gz',
      fileName: 'hi-mr-ur.tzf',
      minBytes: 25 * 1024 * 1024,
    ),
    (
      gzName: 'en-ru-uk.tzf.gz',
      fileName: 'en-ru-uk.tzf',
      minBytes: 25 * 1024 * 1024,
    ),
    (
      gzName: 'silero_vad.onnx.gz',
      fileName: 'silero_vad.onnx',
      minBytes: 1 * 1024 * 1024,
    ),
    (
      gzName: 'tinylid.bin.gz',
      fileName: 'tinylid.bin',
      minBytes: 2 * 1024 * 1024,
    ),
  ];

  static const String defaultContextHint =
      'साक्षी वाणी गीत भजन संहिता यहोवा चरवाहा आज्ञा परमेश्वर धर्मशिक्षा '
      'Sakshi Vani Psalm Geet Catechism';

  /// Approximate combined download size (compressed `.gz`) for HI + EN + VAD + LID.
  static const String downloadSizeLabel = '~68 MB';

  /// Returns true when `libtinyasr.so` can be opened on this device ABI
  /// (`arm64-v8a` and `x86_64` Android supported).
  bool isNativeRuntimeAvailable() {
    if (!Platform.isAndroid) return false;
    try {
      DynamicLibrary.open('libtinyasr.so');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Directory> _modelsDir() async {
    final Directory docs = await getApplicationDocumentsDirectory();
    final Directory dir = Directory(p.join(docs.path, _subDir));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<bool> isDownloaded() async {
    final Directory dir = await _modelsDir();
    for (final a in _assets) {
      final File f = File(p.join(dir.path, a.fileName));
      if (!await f.exists() || await f.length() < a.minBytes) {
        return false;
      }
    }
    return true;
  }

  Future<void> deleteModel() async {
    final Directory docs = await getApplicationDocumentsDirectory();
    final Directory dir = Directory(p.join(docs.path, _subDir));
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  /// Downloads and decompresses all 4 TinyASR model files once on demand.
  /// Reports normalized overall progress `0..1` via [onProgress].
  Future<void> ensureDownloaded({
    void Function(double progress)? onProgress,
  }) async {
    if (await isDownloaded()) {
      onProgress?.call(1.0);
      return;
    }

    final Directory dir = await _modelsDir();
    final http.Client client = http.Client();
    const int estimatedTotalBytes = 71061397; // ~67.8 MiB gzipped total
    int completedBytes = 0;

    try {
      for (final a in _assets) {
        final File dest = File(p.join(dir.path, a.fileName));
        if (await dest.exists() && await dest.length() >= a.minBytes) {
          continue;
        }

        final String url = '$_baseUrl/${a.gzName}';
        final http.Request req = http.Request('GET', Uri.parse(url));
        final http.StreamedResponse resp =
            await client.send(req).timeout(const Duration(minutes: 10));
        if (resp.statusCode != 200) {
          throw StateError(
            'TinyASR download failed for ${a.gzName} (${resp.statusCode}).',
          );
        }

        final File gzTemp = File('${dest.path}.gz.part');
        final IOSink sink = gzTemp.openWrite();
        int fileBytes = 0;
        await for (final List<int> chunk in resp.stream) {
          sink.add(chunk);
          fileBytes += chunk.length;
          final double frac =
              ((completedBytes + fileBytes) / estimatedTotalBytes).clamp(0.0, 0.96);
          onProgress?.call(frac);
        }
        await sink.close();
        completedBytes += fileBytes;

        final String gzPath = gzTemp.path;
        final String outPartPath = '${dest.path}.part';
        await Isolate.run<void>(() {
          final List<int> compressed = File(gzPath).readAsBytesSync();
          final List<int> raw = gzip.decode(compressed);
          File(outPartPath).writeAsBytesSync(raw, flush: true);
        });
        if (await gzTemp.exists()) await gzTemp.delete();
        final File outPart = File(outPartPath);
        if (await dest.exists()) await dest.delete();
        await outPart.rename(dest.path);
      }
      onProgress?.call(1.0);
    } finally {
      client.close();
    }
  }

  /// Convenience wrapper returning plain text.
  Future<String> transcribeFile(
    String wavPath, {
    String language = 'hi',
    String? contextHint,
  }) async {
    final TinyAsrTranscript res = await transcribeDetailed(
      wavPath,
      language: language,
      contextHint: contextHint,
    );
    return res.text;
  }

  /// Transcribes a local 16 kHz mono WAV file (16-bit PCM or 32-bit float PCM)
  /// inside a background isolate with word-level timestamps and optional
  /// context biasing.
  ///
  /// Pass `language: 'auto'` to let `tinylid` pick between Hindi and English
  /// automatically before decoding.
  Future<TinyAsrTranscript> transcribeDetailed(
    String wavPath, {
    String language = 'auto',
    String? contextHint,
    int beam = 4,
  }) async {
    if (!await isDownloaded()) {
      throw StateError('TinyASR models are not downloaded yet.');
    }
    final Directory dir = await _modelsDir();
    final String hiPath = p.join(dir.path, 'hi-mr-ur.tzf');
    final String enPath = p.join(dir.path, 'en-ru-uk.tzf');
    final String vadPath = p.join(dir.path, 'silero_vad.onnx');
    final String lidPath = p.join(dir.path, 'tinylid.bin');
    final String effectiveContext =
        (contextHint == null || contextHint.trim().isEmpty)
            ? defaultContextHint
            : contextHint.trim();

    return Isolate.run<TinyAsrTranscript>(() {
      final Float32List samples =
          decodeWavToFloat32(File(wavPath).readAsBytesSync());
      if (samples.isEmpty) {
        return const TinyAsrTranscript(
          text: '',
          language: 'hi',
          words: <TinyAsrWord>[],
        );
      }

      final _TinyAsrBindings ffi = _TinyAsrBindings.open();
      String selectedLang = language == 'en' ? 'en' : 'hi';
      double confidence = 1.0;

      final Pointer<Float> pcmPtr = calloc<Float>(samples.length);
      try {
        pcmPtr.asTypedList(samples.length).setAll(0, samples);

        if (language == 'auto') {
          final Uint8List lidBytes = File(lidPath).readAsBytesSync();
          final Uint8List vadBytes = File(vadPath).readAsBytesSync();
          final Pointer<Uint8> lidBuf = calloc<Uint8>(lidBytes.length);
          final Pointer<Uint8> vadBuf = calloc<Uint8>(vadBytes.length);
          final Pointer<Utf8> candidates = 'hi,en'.toNativeUtf8();
          final Pointer<Utf8> langOut = calloc<Uint8>(32).cast<Utf8>();
          final Pointer<Float> probOut = calloc<Float>(1);
          Pointer<Void> lid = nullptr;
          try {
            lidBuf.asTypedList(lidBytes.length).setAll(0, lidBytes);
            vadBuf.asTypedList(vadBytes.length).setAll(0, vadBytes);
            lid = ffi.lidLoad(lidBuf, lidBytes.length);
            if (lid != nullptr) {
              ffi.lidSetVad(lid, vadBuf, vadBytes.length);
              final int rc = ffi.lidDetect(
                lid,
                pcmPtr,
                samples.length,
                candidates,
                langOut,
                32,
                probOut,
              );
              if (rc == 1) {
                final String detected = langOut.toDartString().trim();
                if (detected == 'en' || detected == 'hi') {
                  selectedLang = detected;
                  confidence = probOut.value;
                }
              }
            }
          } finally {
            if (lid != nullptr) ffi.lidFree(lid);
            calloc.free(lidBuf);
            calloc.free(vadBuf);
            calloc.free(candidates);
            calloc.free(langOut);
            calloc.free(probOut);
          }
        }

        final String modelPath = selectedLang == 'en' ? enPath : hiPath;
        final Pointer<Utf8> modelPathPtr = modelPath.toNativeUtf8();
        final Pointer<Utf8> vadPathPtr = vadPath.toNativeUtf8();
        final Pointer<Utf8> langPtr = selectedLang.toNativeUtf8();
        final Pointer<Utf8> errBuf = calloc<Uint8>(512).cast<Utf8>();
        Pointer<Void> models = nullptr;
        Pointer<Void> fileHandle = nullptr;
        Pointer<Utf8> ctxPtr = nullptr;

        try {
          models = ffi.loadFile(modelPathPtr, vadPathPtr, errBuf, 512);
          if (models == nullptr) {
            throw StateError('tinyasr_load_file failed: ${errBuf.toDartString()}');
          }
          ffi.setThreads(models, 2);

          fileHandle = ffi.fileNew(models, langPtr, beam, errBuf, 512);
          if (fileHandle == nullptr) {
            throw StateError('tinyasr_file_new failed: ${errBuf.toDartString()}');
          }

          if (effectiveContext.isNotEmpty) {
            ctxPtr = effectiveContext.toNativeUtf8();
            ffi.fileSetContext(fileHandle, ctxPtr, nullptr, nullptr, 1.6);
          }

          final List<TinyAsrWord> words = <TinyAsrWord>[];
          void drain() {
            while (true) {
              final Pointer<Utf8> jsonPtr = ffi.fileNext(fileHandle);
              if (jsonPtr == nullptr) break;
              final String rawJson = jsonPtr.toDartString();
              final dynamic parsed = jsonDecode(rawJson);
              if (parsed is List<dynamic>) {
                for (final dynamic item in parsed) {
                  if (item is Map<String, dynamic>) {
                    final String t = (item['text'] as String? ?? '').trim();
                    if (t.isEmpty) continue;
                    words.add(
                      TinyAsrWord(
                        text: t,
                        start: (item['start'] as num?)?.toDouble() ?? 0.0,
                        end: (item['end'] as num?)?.toDouble() ?? 0.0,
                      ),
                    );
                  }
                }
              }
            }
          }

          ffi.filePush(fileHandle, pcmPtr, samples.length);
          drain();
          ffi.fileFinish(fileHandle);
          drain();

          final String fullText =
              words.map((TinyAsrWord w) => w.text).join(' ').trim();
          return TinyAsrTranscript(
            text: fullText,
            language: selectedLang,
            words: words,
            detectedConfidence: confidence,
          );
        } finally {
          if (ctxPtr != nullptr) calloc.free(ctxPtr);
          if (fileHandle != nullptr) ffi.fileFree(fileHandle);
          if (models != nullptr) ffi.free(models);
          calloc.free(modelPathPtr);
          calloc.free(vadPathPtr);
          calloc.free(langPtr);
          calloc.free(errBuf);
        }
      } finally {
        calloc.free(pcmPtr);
      }
    });
  }
  /// Decodes a standard mono WAV (16-bit signed PCM or 32-bit float PCM) into
  /// normalized float32 samples in `[-1.0, 1.0]`.
  static Float32List decodeWavToFloat32(Uint8List bytes) {
    if (bytes.length < 44) return Float32List(0);
    final ByteData bd = ByteData.sublistView(bytes);
    int pos = 12;
    int audioFormat = 1; // 1 = PCM, 3 = IEEE float
    int bitsPerSample = 16;
    int channels = 1;
    int dataStart = -1;
    int dataLen = 0;

    while (pos + 8 <= bytes.length) {
      final String id =
          ascii.decode(bytes.sublist(pos, pos + 4), allowInvalid: true);
      final int size = bd.getUint32(pos + 4, Endian.little);
      pos += 8;
      if (id == 'fmt ' && pos + 16 <= bytes.length) {
        audioFormat = bd.getUint16(pos, Endian.little);
        channels = bd.getUint16(pos + 2, Endian.little);
        bitsPerSample = bd.getUint16(pos + 14, Endian.little);
      } else if (id == 'data') {
        dataStart = pos;
        dataLen = (pos + size <= bytes.length) ? size : (bytes.length - pos);
        break;
      }
      pos += size + (size & 1);
    }

    if (dataStart < 0 || dataLen <= 0 || channels <= 0) {
      return Float32List(0);
    }

    final int bytesPerSample = bitsPerSample ~/ 8;
    if (bytesPerSample <= 0) return Float32List(0);
    final int frameBytes = bytesPerSample * channels;
    final int frames = dataLen ~/ frameBytes;
    final Float32List out = Float32List(frames);

    if (audioFormat == 3 && bitsPerSample == 32) {
      for (int i = 0; i < frames; i++) {
        out[i] = bd
            .getFloat32(dataStart + i * frameBytes, Endian.little)
            .clamp(-1.0, 1.0);
      }
    } else if (bitsPerSample == 16) {
      for (int i = 0; i < frames; i++) {
        final int s = bd.getInt16(dataStart + i * frameBytes, Endian.little);
        out[i] = s / 32768.0;
      }
    } else {
      return Float32List(0);
    }
    return out;
  }
}

class _TinyAsrBindings {
  _TinyAsrBindings._(this.lib)
      : loadFile = lib
            .lookupFunction<
                Pointer<Void> Function(
                  Pointer<Utf8>,
                  Pointer<Utf8>,
                  Pointer<Utf8>,
                  Size,
                ),
                Pointer<Void> Function(
                  Pointer<Utf8>,
                  Pointer<Utf8>,
                  Pointer<Utf8>,
                  int,
                )>('tinyasr_load_file'),
        free = lib.lookupFunction<Void Function(Pointer<Void>),
            void Function(Pointer<Void>)>('tinyasr_free'),
        setThreads = lib.lookupFunction<Void Function(Pointer<Void>, Uint32),
            void Function(Pointer<Void>, int)>('tinyasr_set_threads'),
        fileNew = lib.lookupFunction<
            Pointer<Void> Function(
              Pointer<Void>,
              Pointer<Utf8>,
              Uint32,
              Pointer<Utf8>,
              Size,
            ),
            Pointer<Void> Function(
              Pointer<Void>,
              Pointer<Utf8>,
              int,
              Pointer<Utf8>,
              int,
            )>('tinyasr_file_new'),
        fileSetContext = lib.lookupFunction<
            Void Function(
              Pointer<Void>,
              Pointer<Utf8>,
              Pointer<Utf8>,
              Pointer<Utf8>,
              Float,
            ),
            void Function(
              Pointer<Void>,
              Pointer<Utf8>,
              Pointer<Utf8>,
              Pointer<Utf8>,
              double,
            )>('tinyasr_file_set_context'),
        filePush = lib.lookupFunction<
            Void Function(Pointer<Void>, Pointer<Float>, Size),
            void Function(Pointer<Void>, Pointer<Float>, int)>('tinyasr_file_push'),
        fileFinish = lib.lookupFunction<Void Function(Pointer<Void>),
            void Function(Pointer<Void>)>('tinyasr_file_finish'),
        fileNext = lib.lookupFunction<Pointer<Utf8> Function(Pointer<Void>),
            Pointer<Utf8> Function(Pointer<Void>)>('tinyasr_file_next'),
        fileFree = lib.lookupFunction<Void Function(Pointer<Void>),
            void Function(Pointer<Void>)>('tinyasr_file_free'),
        lidLoad = lib.lookupFunction<
            Pointer<Void> Function(Pointer<Uint8>, Size),
            Pointer<Void> Function(Pointer<Uint8>, int)>('tinylid_load'),
        lidFree = lib.lookupFunction<Void Function(Pointer<Void>),
            void Function(Pointer<Void>)>('tinylid_free'),
        lidSetVad = lib.lookupFunction<
            Int32 Function(Pointer<Void>, Pointer<Uint8>, Size),
            int Function(Pointer<Void>, Pointer<Uint8>, int)>('tinylid_set_vad'),
        lidDetect = lib.lookupFunction<
            Int32 Function(
              Pointer<Void>,
              Pointer<Float>,
              Size,
              Pointer<Utf8>,
              Pointer<Utf8>,
              Size,
              Pointer<Float>,
            ),
            int Function(
              Pointer<Void>,
              Pointer<Float>,
              int,
              Pointer<Utf8>,
              Pointer<Utf8>,
              int,
              Pointer<Float>,
            )>('tinylid_detect');

  factory _TinyAsrBindings.open() =>
      _TinyAsrBindings._(DynamicLibrary.open('libtinyasr.so'));

  final DynamicLibrary lib;
  final Pointer<Void> Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, int)
      loadFile;
  final void Function(Pointer<Void>) free;
  final void Function(Pointer<Void>, int) setThreads;
  final Pointer<Void> Function(Pointer<Void>, Pointer<Utf8>, int, Pointer<Utf8>, int)
      fileNew;
  final void Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, double)
      fileSetContext;
  final void Function(Pointer<Void>, Pointer<Float>, int) filePush;
  final void Function(Pointer<Void>) fileFinish;
  final Pointer<Utf8> Function(Pointer<Void>) fileNext;
  final void Function(Pointer<Void>) fileFree;
  final Pointer<Void> Function(Pointer<Uint8>, int) lidLoad;
  final void Function(Pointer<Void>) lidFree;
  final int Function(Pointer<Void>, Pointer<Uint8>, int) lidSetVad;
  final int Function(
    Pointer<Void>,
    Pointer<Float>,
    int,
    Pointer<Utf8>,
    Pointer<Utf8>,
    int,
    Pointer<Float>,
  ) lidDetect;
}
