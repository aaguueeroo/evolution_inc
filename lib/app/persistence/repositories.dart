// Stores (architecture §14): interfaces with file and preference
// implementations, and in-memory fakes for tests.

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../settings.dart';

/// The one save slot (§11.1).
abstract interface class SaveRepository {
  /// The saved run, or null when there is none. Throws [FormatException]
  /// when the file can't be read.
  Future<Map<String, Object?>?> read();
  Future<void> write(Map<String, Object?> save);
  Future<void> clear();
}

/// A JSON file in the app's documents, written atomically (tmp + rename).
final class FileSaveRepository implements SaveRepository {
  FileSaveRepository([this._directory]);

  final Directory? _directory;

  Future<File> _file() async {
    final dir = _directory ?? Directory('${(await getApplicationDocumentsDirectory()).path}/saves');
    await dir.create(recursive: true);
    return File('${dir.path}/current_run.json');
  }

  @override
  Future<Map<String, Object?>?> read() async {
    final f = await _file();
    if (!await f.exists()) return null;
    final decoded = jsonDecode(await f.readAsString());
    if (decoded is! Map) throw const FormatException('save is not an object');
    return decoded.cast<String, Object?>();
  }

  @override
  Future<void> write(Map<String, Object?> save) async {
    final f = await _file();
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(save), flush: true);
    await tmp.rename(f.path);
  }

  @override
  Future<void> clear() async {
    final f = await _file();
    if (await f.exists()) await f.delete();
  }
}

final class MemorySaveRepository implements SaveRepository {
  Map<String, Object?>? saved;

  @override
  Future<Map<String, Object?>?> read() async =>
      saved == null ? null : (jsonDecode(jsonEncode(saved)) as Map).cast<String, Object?>();

  @override
  Future<void> write(Map<String, Object?> save) async => saved = save;

  @override
  Future<void> clear() async => saved = null;
}

/// Best eras (§14): the top entries by score, stored as JSON with a schema
/// version.
abstract interface class LeaderboardRepository {
  Future<List<Map<String, Object?>>> load();
  Future<void> store(List<Map<String, Object?>> entries);
}

final class FileLeaderboardRepository implements LeaderboardRepository {
  FileLeaderboardRepository([this._directory]);

  final Directory? _directory;
  static const schemaVersion = 1;

  Future<File> _file() async {
    final dir = _directory ?? await getApplicationDocumentsDirectory();
    await dir.create(recursive: true);
    return File('${dir.path}/leaderboard.json');
  }

  @override
  Future<List<Map<String, Object?>>> load() async {
    final f = await _file();
    if (!await f.exists()) return [];
    try {
      final j = jsonDecode(await f.readAsString()) as Map;
      return [for (final e in j['entries'] as List) (e as Map).cast<String, Object?>()];
    } on Object {
      return []; // an unreadable board starts over rather than blocking play
    }
  }

  @override
  Future<void> store(List<Map<String, Object?>> entries) async {
    final f = await _file();
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode({'schemaVersion': schemaVersion, 'entries': entries}), flush: true);
    await tmp.rename(f.path);
  }
}

final class MemoryLeaderboardRepository implements LeaderboardRepository {
  List<Map<String, Object?>> entries = [];

  @override
  Future<List<Map<String, Object?>>> load() async => [...entries];

  @override
  Future<void> store(List<Map<String, Object?>> entries) async => this.entries = [...entries];
}

final class PreferencesSettingsRepository implements SettingsRepository {
  static const _key = 'settings.v1';

  @override
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
    } on Object {
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(settings.toJson()));
  }
}

final class MemorySettingsRepository implements SettingsRepository {
  MemorySettingsRepository([this.settings = const AppSettings()]);

  AppSettings settings;

  @override
  Future<AppSettings> load() async => settings;

  @override
  Future<void> save(AppSettings settings) async => this.settings = settings;
}
