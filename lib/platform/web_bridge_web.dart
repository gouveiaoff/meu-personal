import 'dart:js_interop';

import 'package:sqflite/sqflite.dart' show DatabaseFactory;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

/// SQLite em WebAssembly, salvo no próprio navegador (IndexedDB).
DatabaseFactory? webDatabaseFactory() => databaseFactoryFfiWeb;

/// Abre (Calendário) ou baixa (backup) um arquivo gerado no app.
void openFile({required String name, required String mime, required String content, bool download = true}) {
  final blob = web.Blob([content.toJS].toJS, web.BlobPropertyBag(type: mime));
  final url = web.URL.createObjectURL(blob);
  final a = web.HTMLAnchorElement()
    ..href = url
    ..target = '_blank';
  if (download) a.download = name;
  web.document.body!.append(a);
  a.click();
  a.remove();
  Future<void>.delayed(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
}
