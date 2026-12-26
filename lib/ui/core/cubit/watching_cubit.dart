import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// A cubit whose state follows one or more repositories.
abstract class WatchingCubit<S> extends Cubit<S> {
  WatchingCubit(super.initialState);

  final _subscriptions = <StreamSubscription<Object?>>[];

  /// Calls [onChange] whenever any of [sources] changes, until closed.
  @protected
  void watch(List<Stream<Object?>> sources, VoidCallback onChange) {
    for (final source in sources) {
      _subscriptions.add(source.listen((_) => onChange()));
    }
  }

  @override
  Future<void> close() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    return super.close();
  }
}
