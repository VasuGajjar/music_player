import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/services/json_store.dart';

void main() {
  late Directory folder;

  setUp(() => folder = Directory.systemTemp.createTempSync('json_store'));
  tearDown(() => folder.deleteSync(recursive: true));

  File file(String name) => File('${folder.path}/$name');

  JsonStore<List<String>> storeOf(String name) => JsonStore(
    file(name),
    toJson: (value) => value,
    fromJson: (json) => (json! as List).cast(),
  );

  test('gives back what was saved', () async {
    await storeOf('a.json').save(['x', 'y']);
    expect(await storeOf('a.json').load(), ['x', 'y']);
  });

  test('has nothing before the first save', () async {
    expect(await storeOf('a.json').load(), isNull);
  });

  test('creates the folder it needs', () async {
    await storeOf('deep/down/a.json').save(['x']);
    expect(await storeOf('deep/down/a.json').load(), ['x']);
  });

  test('of many quick saves, the last one stays', () async {
    final store = storeOf('a.json');
    await Future.wait([
      for (var i = 0; i < 50; i++) store.save(['$i', 'x' * (5000 - i * 90)]),
    ]);
    expect((await storeOf('a.json').load())!.first, '49');
    expect(folder.listSync(), hasLength(1));
  });

  test('sets a file it cannot read aside instead of losing it', () async {
    file('a.json').writeAsStringSync('{"half a fi');
    final store = storeOf('a.json');

    expect(await store.load(), isNull);
    await store.save(['new']);
    expect(await storeOf('a.json').load(), ['new']);
    expect(file('a.json.unreadable').readAsStringSync(), '{"half a fi');
  });

  test('sets a file of another shape aside too', () async {
    file('a.json').writeAsStringSync('{"valid": "but not a list"}');
    expect(await storeOf('a.json').load(), isNull);
    expect(file('a.json.unreadable').existsSync(), isTrue);
  });
}
