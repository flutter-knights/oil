import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/product.dart';

enum ProductWrite { idle, inProgress, stopped, reactivated, failed }

sealed class ProductsState extends Equatable {
  const ProductsState();

  @override
  List<Object?> get props => const [];
}

final class ProductsLoading extends ProductsState {
  const ProductsLoading();
}

final class ProductsLoaded extends ProductsState {
  final List<Product> active;
  final List<Product> stopped;
  final String query;
  final ProductWrite write;
  final Failure? writeFailure;

  const ProductsLoaded({
    required this.active,
    required this.stopped,
    this.query = '',
    this.write = ProductWrite.idle,
    this.writeFailure,
  });

  @override
  List<Object?> get props => [active, stopped, query, write, writeFailure];
}

final class ProductsError extends ProductsState {
  final Failure failure;

  const ProductsError({required this.failure});

  @override
  List<Object?> get props => [failure];
}
