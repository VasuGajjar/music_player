import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

/// The message at the top of the screen, or null when there is none.
class ToastCubit extends Cubit<String?> {
  /// Shows what [announcements] says, on top of what [show] is told to.
  ToastCubit({Stream<String> announcements = const Stream.empty()})
    : super(null) {
    _announcements = announcements.listen(show);
  }

  static const _visibleFor = Duration(milliseconds: 2400);

  late final StreamSubscription<void> _announcements;
  Timer? _timer;

  void show(String message) {
    _timer?.cancel();
    emit(message);
    _timer = Timer(_visibleFor, () => emit(null));
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    unawaited(_announcements.cancel());
    return super.close();
  }
}
