import 'dart:convert';
import 'dart:typed_data';

/// Backend'in MJPEG yayınından (multipart/x-mixed-replace) tek tek JPEG kareleri çıkarır.
///
/// Backend her parçaya Content-Length koyuyor (12.3):
///   --frame\r\n
///   Content-Type: image/jpeg\r\n
///   Content-Length: 61234\r\n
///   \r\n
///   <61234 bayt JPEG>\r\n
/// Yani başlığı okuyup tam o kadar bayt alıyoruz; JPEG'in içinde işaret aramaya gerek yok.
/// Ağdan gelen parçalar karelerle hizalı değil: bir kare birkaç parçaya bölünebilir, bir parçada
/// birden çok kare olabilir. Bu yüzden gelen baytlar bir tamponda birikir.
class MjpegParser {
  MjpegParser({this.maxFrameBytes = 5 * 1024 * 1024});

  final int maxFrameBytes;
  static const _maxHeaderBytes = 1024; // başlık birkaç satır; bundan uzunsa veri bozuk

  Uint8List _buffer = Uint8List(128 * 1024);
  int _length = 0;   // tamponda kaç bayt dolu
  int? _bodyLength;  // null = başlık bekleniyor; sayı = bu kadar baytlık JPEG bekleniyor

  /// Yeni gelen baytları ekler, tamamlanan kareleri döndürür (çoğu zaman 0 ya da 1 kare).
  /// Veri biçimi bozuksa FormatException fırlatır (oynatıcı bağlantıyı yeniden kurar).
  List<Uint8List> add(Uint8List chunk) {
    _append(chunk);
    final frames = <Uint8List>[];
    var pos = 0;
    while (true) {
      final bodyLength = _bodyLength;
      if (bodyLength == null) {
        final headerEnd = _indexOfBlankLine(pos);
        if (headerEnd < 0) {
          if (_length - pos > _maxHeaderBytes) {
            throw const FormatException('MJPEG part header is too long');
          }
          break; // başlığın geri kalanı sonraki parçada
        }
        _bodyLength = _contentLength(latin1.decode(Uint8List.sublistView(_buffer, pos, headerEnd)));
        pos = headerEnd + 4; // "\r\n\r\n"
      } else {
        if (_length - pos < bodyLength) {
          break; // karenin geri kalanı sonraki parçada
        }
        // Kopya: tampon yeniden kullanılacağı için kare kendi belleğine sahip olmalı
        frames.add(Uint8List.fromList(Uint8List.sublistView(_buffer, pos, pos + bodyLength)));
        pos += bodyLength;
        _bodyLength = null;
      }
    }
    // Kullanılan baytları at, kalanı tamponun başına kaydır
    _buffer.setRange(0, _length - pos, _buffer, pos);
    _length -= pos;
    return frames;
  }

  void _append(Uint8List chunk) {
    if (_length + chunk.length > _buffer.length) {
      var size = _buffer.length * 2;
      while (size < _length + chunk.length) {
        size *= 2;
      }
      _buffer = Uint8List(size)..setRange(0, _length, _buffer);
    }
    _buffer.setRange(_length, _length + chunk.length, chunk);
    _length += chunk.length;
  }

  /// "\r\n\r\n" (başlığın bittiği boş satır) nerede? Yoksa -1.
  int _indexOfBlankLine(int from) {
    for (var i = from; i + 3 < _length; i++) {
      if (_buffer[i] == 13 && _buffer[i + 1] == 10 && _buffer[i + 2] == 13 && _buffer[i + 3] == 10) {
        return i;
      }
    }
    return -1;
  }

  int _contentLength(String header) {
    // Başlık satırları: "--frame", "Content-Type: …", "Content-Length: …" (önceki karenin \r\n'i de başta olabilir)
    for (final line in header.split('\r\n')) {
      final colon = line.indexOf(':');
      if (colon > 0 && line.substring(0, colon).trim().toLowerCase() == 'content-length') {
        final value = int.tryParse(line.substring(colon + 1).trim());
        if (value == null || value <= 0 || value > maxFrameBytes) {
          throw FormatException('Invalid MJPEG Content-Length: $value');
        }
        return value;
      }
    }
    throw const FormatException('MJPEG part has no Content-Length');
  }
}

/// Bayt akışını kare akışına çevirir. Dönen akışa abonelik bırakılınca (cancel) alttaki
/// bayt akışı da bırakılır → HTTP bağlantısı kapanır.
Stream<Uint8List> mjpegFrames(Stream<Uint8List> bytes) async* {
  final parser = MjpegParser();
  await for (final chunk in bytes) {
    for (final frame in parser.add(chunk)) {
      yield frame;
    }
  }
}
