import 'package:sqflite/sqflite.dart';

/// No Android o banco padrão do sqflite já serve.
DatabaseFactory? webDatabaseFactory() => null;

/// Só existe no site.
void openFile({required String name, required String mime, required String content, bool download = true}) =>
    throw UnsupportedError('Só no site');
