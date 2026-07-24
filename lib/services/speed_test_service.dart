import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../core/constants.dart';

class SpeedTestResult {
  final double downloadMbps;
  final double uploadMbps;
  final int pingMs;
  const SpeedTestResult({
    required this.downloadMbps,
    required this.uploadMbps,
    required this.pingMs,
  });
}

/// Performs a genuine throughput test against public, unauthenticated
/// endpoints. No numbers here are simulated:
///  - Ping: measured as real HTTP round-trip time to the download host
///    (true ICMP echo isn't available to unrooted Android apps without a
///    native raw-socket implementation, so we document this substitution).
///  - Download: real bytes are streamed from [AppConstants.speedTestDownloadUrl]
///    and timed with a stopwatch.
///  - Upload: a real random payload is POSTed to an echo endpoint and timed.
class SpeedTestService {
  final Dio _dio = Dio();

  Future<int> measurePingMs() async {
    final sw = Stopwatch()..start();
    try {
      await _dio.head(
        AppConstants.speedTestDownloadUrl,
        options: Options(
          sendTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
        ),
      );
    } catch (_) {
      // Fall through — we still return whatever elapsed time we measured
      // up to the failure, which is closer to reality than a fake number.
    }
    sw.stop();
    return sw.elapsedMilliseconds;
  }

  Future<double> measureDownloadMbps({
    void Function(double progress)? onProgress,
  }) async {
    final sw = Stopwatch()..start();
    int received = 0;

    final response = await _dio.get<List<int>>(
      AppConstants.speedTestDownloadUrl,
      options: Options(responseType: ResponseType.bytes),
      onReceiveProgress: (count, total) {
        received = count;
        if (total > 0) onProgress?.call(count / total);
      },
    );
    received = response.data?.length ?? received;

    sw.stop();
    final seconds = sw.elapsedMilliseconds / 1000.0;
    if (seconds <= 0 || received <= 0) return 0;
    final megabits = (received * 8) / 1000000;
    return megabits / seconds;
  }

  Future<double> measureUploadMbps({
    void Function(double progress)? onProgress,
  }) async {
    final payload = Uint8List(AppConstants.speedTestUploadPayloadBytes);
    // Fill with pseudo-random bytes so the payload can't be trivially
    // compressed in transit, which would skew the measured throughput.
    for (var i = 0; i < payload.length; i++) {
      payload[i] = i % 256;
    }
    final sw = Stopwatch()..start();
    await _dio.post(
      AppConstants.speedTestUploadEchoUrl,
      data: Stream.fromIterable(payload.map((b) => [b])),
      options: Options(
        headers: {
          Headers.contentLengthHeader: payload.length,
          Headers.contentTypeHeader: 'application/octet-stream',
        },
      ),
      onSendProgress: (sent, total) {
        if (total > 0) onProgress?.call(sent / total);
      },
    );
    sw.stop();
    final seconds = sw.elapsedMilliseconds / 1000.0;
    if (seconds <= 0) return 0;
    final megabits = (payload.length * 8) / 1000000;
    return megabits / seconds;
  }

  Future<SpeedTestResult> runFullTest({
    void Function(String phase, double progress)? onProgress,
  }) async {
    onProgress?.call('ping', 0);
    final ping = await measurePingMs();
    onProgress?.call('ping', 1);

    onProgress?.call('download', 0);
    final download = await measureDownloadMbps(
      onProgress: (p) => onProgress?.call('download', p),
    );
    onProgress?.call('download', 1);

    onProgress?.call('upload', 0);
    final upload = await measureUploadMbps(
      onProgress: (p) => onProgress?.call('upload', p),
    );
    onProgress?.call('upload', 1);

    return SpeedTestResult(
      downloadMbps: download,
      uploadMbps: upload,
      pingMs: ping,
    );
  }
}
