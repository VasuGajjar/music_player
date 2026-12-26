import 'package:equatable/equatable.dart';

import 'cover_style.dart';

class Mood extends Equatable {
  const Mood({required this.id, required this.name, required this.cover});

  final String id;
  final String name;
  final CoverStyle cover;

  @override
  List<Object?> get props => [id, name, cover];
}
