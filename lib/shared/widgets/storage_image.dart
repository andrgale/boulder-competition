import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Immagine di un bucket privato di Supabase Storage, identificata dal path.
///
/// Al posto di un link firmato (che scade: se Flutter libera la cache delle
/// immagini, per esempio con l'app in background, il nuovo caricamento usa il
/// link scaduto e la foto sparisce finché non si rigenera il link) il file si
/// scarica con la sessione dell'utente, che Supabase rinnova da sola.
/// I byte restano in [StorageImageCache]: se l'immagine esce dalla cache di
/// Flutter viene ridecodificata senza riscaricarla.
///
/// Il path di una foto cambia a ogni sostituzione, quindi non serve
/// invalidare nulla quando l'utente carica una foto nuova.
@immutable
class StorageImage extends ImageProvider<StorageImage> {
  const StorageImage(this.path, {this.bucket = profilePhotoBucket});

  /// Bucket delle foto profilo degli utenti.
  static const String profilePhotoBucket = 'foto-profilo';

  final String bucket;
  final String path;

  /// Provider ridimensionato in decodifica a [logicalSize] (lato, in pixel
  /// logici) per la densità dello schermo: per gli avatar non serve tenere
  /// in memoria la foto a piena risoluzione.
  static ImageProvider avatar(
    String path, {
    required double logicalSize,
    required double devicePixelRatio,
  }) => ResizeImage(
    StorageImage(path),
    width: (logicalSize * devicePixelRatio).ceil(),
    policy: ResizeImagePolicy.fit,
  );

  @override
  Future<StorageImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<StorageImage>(this);

  @override
  ImageStreamCompleter loadImage(
    StorageImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: _loadCodec(key, decode),
    scale: 1,
    debugLabel: '${key.bucket}/${key.path}',
    informationCollector: () => <DiagnosticsNode>[
      DiagnosticsProperty<ImageProvider>('Image provider', this),
    ],
  );

  Future<ui.Codec> _loadCodec(
    StorageImage key,
    ImageDecoderCallback decode,
  ) async {
    try {
      final bytes = await StorageImageCache.instance.bytes(
        key.bucket,
        key.path,
      );
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      return await decode(buffer);
    } catch (_) {
      // Come NetworkImage: un errore non resta in cache, al prossimo
      // build si riprova.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is StorageImage && other.bucket == bucket && other.path == path;

  @override
  int get hashCode => Object.hash(bucket, path);

  @override
  String toString() => 'StorageImage("$bucket/$path")';
}

/// Cache in memoria (LRU, limitata in byte) dei file scaricati da Storage,
/// condivisa da tutta l'app. Download concorrenti dello stesso file vengono
/// uniti in uno solo.
class StorageImageCache {
  StorageImageCache._();

  static final StorageImageCache instance = StorageImageCache._();

  /// Spazio massimo occupato dai byte in cache.
  static const int maxBytes = 60 * 1024 * 1024;

  /// Tentativi di download prima di arrendersi (rete instabile).
  static const List<Duration> _retryDelays = [
    Duration(seconds: 1),
    Duration(seconds: 3),
  ];

  /// Ordine di inserimento = ordine d'uso (il più vecchio è il primo).
  final Map<String, Uint8List> _bytes = <String, Uint8List>{};
  final Map<String, Future<Uint8List>> _pending = {};
  int _totalBytes = 0;

  Future<Uint8List> bytes(String bucket, String path) {
    final key = '$bucket/$path';
    final cached = _bytes.remove(key);
    if (cached != null) {
      _bytes[key] = cached; // in coda: usato di recente
      return Future<Uint8List>.value(cached);
    }
    return _pending.putIfAbsent(key, () async {
      try {
        final data = await _download(bucket, path);
        _put(key, data);
        return data;
      } finally {
        _pending.remove(key);
      }
    });
  }

  /// Toglie un file dalla cache (per esempio dopo l'eliminazione).
  void remove(String path, {String bucket = StorageImage.profilePhotoBucket}) {
    final data = _bytes.remove('$bucket/$path');
    if (data != null) _totalBytes -= data.lengthInBytes;
    PaintingBinding.instance.imageCache.evict(
      StorageImage(path, bucket: bucket),
      includeLive: true,
    );
  }

  Future<Uint8List> _download(String bucket, String path) async {
    final storage = Supabase.instance.client.storage.from(bucket);
    for (var attempt = 0; ; attempt++) {
      try {
        return await storage.download(path);
      } on StorageException catch (error) {
        // File inesistente o non autorizzato: inutile riprovare.
        final status = int.tryParse(error.statusCode ?? '');
        if (status != null && status >= 400 && status < 500) rethrow;
        if (attempt >= _retryDelays.length) rethrow;
      } catch (_) {
        if (attempt >= _retryDelays.length) rethrow;
      }
      await Future<void>.delayed(_retryDelays[attempt]);
    }
  }

  void _put(String key, Uint8List data) {
    if (data.lengthInBytes > maxBytes) return;
    final old = _bytes.remove(key);
    if (old != null) _totalBytes -= old.lengthInBytes;
    _bytes[key] = data;
    _totalBytes += data.lengthInBytes;
    while (_totalBytes > maxBytes && _bytes.isNotEmpty) {
      final oldest = _bytes.keys.first;
      _totalBytes -= _bytes.remove(oldest)!.lengthInBytes;
    }
  }
}
