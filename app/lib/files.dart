import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

const _channel = MethodChannel('same_sheet/files');

/// Puts the PDF in the phone's Download folder and returns its address,
/// or null on Android 9 and older, where that needs an extra permission.
Future<String?> saveToDownloads(String name, Uint8List bytes) =>
    _channel.invokeMethod<String>('save', {'name': name, 'bytes': bytes});

/// False when the phone has no app that opens PDF files.
Future<bool> openPdf(String uri) async => await _channel.invokeMethod<bool>('open', uri) ?? false;

Future<void> sharePdf(String name, Uint8List bytes) => SharePlus.instance.share(
  ShareParams(files: [XFile.fromData(bytes, mimeType: 'application/pdf')], fileNameOverrides: [name]),
);
