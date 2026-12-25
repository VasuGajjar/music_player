import 'dart:convert';
import 'dart:io';

/// Keeps one value in one file.
class JsonStore<T> {
  JsonStore(this._file, {required this._toJson, required this._fromJson});

  final File _file;
  final Object? Function(T value) _toJson;
  final T Function(Object? json) _fromJson;

  Future<void> _lastSave = Future.value();

  /// The value saved last, or null if there is none.
  ///
  /// A file that can't be read is set aside under another name, so the next
  /// [save] doesn't destroy what may still be rescued from it.
  Future<T?> load() async {
    if (!await _file.exists()) return null;
    try {
      return _fromJson(jsonDecode(await _file.readAsString()));
    } on Object {
      // Errors too: a file of the wrong shape fails a cast.
      await _file.rename('${_file.path}.unreadable');
      return null;
    }
  }

  /// Replaces the file in one go, so being killed half way leaves the old one.
  /// Saves happen in the order they were asked for.
  Future<void> save(T value) {
    final text = jsonEncode(_toJson(value));
    return _lastSave = _lastSave
        .catchError((Object _) {}) // An older save's failure is its own.
        .then((_) async {
          await _file.parent.create(recursive: true);
          final draft = File('${_file.path}.new');
          await draft.writeAsString(text, flush: true);
          await draft.rename(_file.path);
        });
  }
}
