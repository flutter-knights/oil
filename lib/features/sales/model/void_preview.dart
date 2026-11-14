import 'package:equatable/equatable.dart';

class VoidPreview extends Equatable {
  final bool takesStock;
  final bool hasDownPayment;
  final bool hasCollections;
  final List<int> reopens;
  final bool isOpening;

  const VoidPreview({
    this.takesStock = true,
    this.hasDownPayment = false,
    this.hasCollections = false,
    this.reopens = const [],
    this.isOpening = false,
  });

  @override
  List<Object?> get props => [
    takesStock,
    hasDownPayment,
    hasCollections,
    reopens,
    isOpening,
  ];
}
