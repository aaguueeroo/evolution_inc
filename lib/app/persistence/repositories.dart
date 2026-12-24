// Stores (architecture §14): interfaces with file and preference
// implementations, and in-memory fakes for tests.

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../achievements/notebook.dart';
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

/// The field notebook (10-achievements.md §6).
abstract interface class NotebookRepository {
  /// Never throws for a bad file: `Notebook.recovered` says there was one.
  Future<Notebook> load();
  Future<void> store(Notebook book);
}

/// A JSON file with a backup of the one before. A file that can't be read is
/// put aside, never deleted.
final class FileNotebookRepository implements NotebookRepository {
  FileNotebookRepository([this._directory]);

  final Directory? _directory;

  Future<File> _file(String name) async {
    final dir = _directory ?? await getApplicationDocumentsDirectory();
    await dir.create(recursive: true);
    return File('${dir.path}/$name.json');
  }

  @override
  Future<Notebook> load() async {
    var unreadable = false;
    for (final name in ['notebook', 'notebook.bak']) {
      final f = await _file(name);
      if (!await f.exists()) continue;
      try {
        final book = Notebook.fromJson(jsonDecode(await f.readAsString()));
        return unreadable ? (book..recovered = true) : book;
      } on Object {
        unreadable = true;
        await _putAside(f);
      }
    }
    return Notebook()..recovered = unreadable;
  }

  Future<void> _putAside(File f) async {
    var aside = await _file('notebook.unreadable');
    for (var n = 2; await aside.exists(); n++) {
      aside = await _file('notebook.unreadable.$n');
    }
    await f.rename(aside.path);
  }

  @override
  Future<void> store(Notebook book) async {
    final text = jsonEncode(book.toJson());
    final f = await _file('notebook');
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(text, flush: true);
    // Copied, not moved: there is never a moment without `notebook`.
    if (await f.exists()) await f.copy((await _file('notebook.bak')).path);
    await tmp.rename(f.path);
  }
}

final class MemoryNotebookRepository implements NotebookRepository {
  Map<String, Object?>? saved;
  int writes = 0;

  @override
  Future<Notebook> load() async => saved == null ? Notebook() : Notebook.fromJson(jsonDecode(jsonEncode(saved)));

  @override
  Future<void> store(Notebook book) async {
    writes++;
    saved = book.toJson();
  }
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
