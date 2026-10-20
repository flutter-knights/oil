import 'package:equatable/equatable.dart';

class VoidPreview extends Equatable {
  final String customerName;
  final bool hasCollections;
  final List<int> reopens;

  const VoidPreview({
    required this.customerName,
    required this.hasCollections,
    this.reopens = const [],
  });

  @override
  List<Object?> get props => [customerName, hasCollections, reopens];
}
