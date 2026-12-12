import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildfire/core/api/mjpeg_parser.dart';

/// Backend'in gönderdiği biçimde bir yayın üretir (12.3: her parçada Content-Length)
Uint8List backendStream(List<List<int>> jpegs) {
  final out = BytesBuilder();
  for (final jpeg in jpegs) {
    out.add(latin1.encode('--frame\r\nContent-Type: image/jpeg\r\nContent-Length: ${jpeg.length}\r\n\r\n'));
    out.add(jpeg);
    out.add(latin1.encode('\r\n'));
  }
  return out.toBytes();
}

void main() {
  // İçinde "\r\n\r\n" geçen bir "JPEG": ayrıştırıcı işarete değil Content-Length'e güvenmeli
  final a = [0xFF, 0xD8, 13, 10, 13, 10, 1, 2, 3, 0xFF, 0xD9];
  final b = [0xFF, 0xD8, 9, 8, 7, 0xFF, 0xD9];

  test('extracts every frame from one chunk', () {
    final frames = MjpegParser().add(backendStream([a, b, a]));
    expect(frames, [a, b, a]);
  });

  test('frames split across chunks of every size are rebuilt exactly', () {
    final stream = backendStream([a, b, a, b]);
    for (var size = 1; size <= stream.length; size++) {
      final parser = MjpegParser();
      final frames = <Uint8List>[];
      for (var i = 0; i < stream.length; i += size) {
        final end = (i + size < stream.length) ? i + size : stream.length;
        frames.addAll(parser.add(Uint8List.sublistView(stream, i, end)));
      }
      expect(frames, [a, b, a, b], reason: 'chunk size $size');
    }
  });

  test('frames larger than the initial buffer survive', () {
    final big = List<int>.generate(300 * 1024, (i) => i % 251);
    expect(MjpegParser().add(backendStream([big])), [big]);
  });

  test('a part without Content-Length is a format error', () {
    final bad = Uint8List.fromList(latin1.encode('--frame\r\nContent-Type: image/jpeg\r\n\r\nabc'));
    expect(() => MjpegParser().add(bad), throwsFormatException);
  });

  test('mjpegFrames turns a byte stream into a frame stream', () async {
    final stream = backendStream([a, b]);
    final chunks = Stream.fromIterable([
      Uint8List.sublistView(stream, 0, 10),
      Uint8List.sublistView(stream, 10),
    ]);
    expect(await mjpegFrames(chunks).toList(), [a, b]);
  });
}
