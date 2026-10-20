import 'package:equatable/equatable.dart';

import 'invoice.dart';

class VoidPreview extends Equatable {
  final Invoice invoice;
  final bool hasCollections;

  const VoidPreview({required this.invoice, required this.hasCollections});

  @override
  List<Object?> get props => [invoice, hasCollections];
}
