import 'package:equatable/equatable.dart';

import 'cover_style.dart';

class Mood extends Equatable {
  const Mood({required this.name, required this.cover});

  final String name;
  final CoverStyle cover;

  @override
  List<Object?> get props => [name, cover];
}
