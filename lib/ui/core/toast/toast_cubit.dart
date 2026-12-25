import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

/// The message at the top of the screen, or null when there is none.
class ToastCubit extends Cubit<String?> {
  ToastCubit() : super(null);

  static const _visibleFor = Duration(milliseconds: 2400);

  Timer? _timer;

  void show(String message) {
    _timer?.cancel();
    emit(message);
    _timer = Timer(_visibleFor, () => emit(null));
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
