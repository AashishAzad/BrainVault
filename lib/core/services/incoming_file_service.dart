import 'dart:async';
import 'package:flutter/services.dart';

class IncomingFileService {
  IncomingFileService._();

  static final IncomingFileService instance = IncomingFileService._();

  static const MethodChannel _methodChannel =
      MethodChannel('brainvault/open_file');
  static const EventChannel _eventChannel =
      EventChannel('brainvault/open_file_events');

  Stream<String>? _fileStream;
  bool _initialFileConsumed = false;

  Future<String?> takeInitialFilePath() async {
    if (_initialFileConsumed) return null;
    _initialFileConsumed = true;
    return _methodChannel.invokeMethod<String>('getInitialFilePath');
  }

  Stream<String> get incomingFiles {
    _fileStream ??= _eventChannel
        .receiveBroadcastStream()
        .where((event) => event is String && event.isNotEmpty)
        .cast<String>()
        .asBroadcastStream();
    return _fileStream!;
  }
}
