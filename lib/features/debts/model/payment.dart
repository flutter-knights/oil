import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import 'allocation.dart';

class Payment extends Equatable {
  final int id;
  final DateTime createdAt;
  final Money amount;
  final List<Allocation> allocations;
  final bool isVoided;
  final bool isCollection;

  const Payment({
    required this.id,
    required this.createdAt,
    required this.amount,
    required this.allocations,
    this.isVoided = false,
    this.isCollection = true,
  });

  @override
  List<Object?> get props => [
    id,
    createdAt,
    amount,
    allocations,
    isVoided,
    isCollection,
  ];
}
