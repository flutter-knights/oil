import 'package:equatable/equatable.dart';

class VoidPreview extends Equatable {
  final bool hasCollections;
  final List<int> reopens;

  const VoidPreview({required this.hasCollections, this.reopens = const []});

  @override
  List<Object?> get props => [hasCollections, reopens];
}
