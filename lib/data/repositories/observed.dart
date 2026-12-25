import 'dart:async';

/// A value and the stream of its changes. Every repository keeps its state in
/// one, and exposes it as `current` and `changes`.
class Observed<T> {
  Observed(this._value);

  final _changes = StreamController<T>.broadcast();
  T _value;

  T get value => _value;

  set value(T next) {
    if (next == _value) return;
    _value = next;
    _changes.add(next);
  }

  Stream<T> get changes => _changes.stream;

  bool get isClosed => _changes.isClosed;

  void close() => unawaited(_changes.close());
}
