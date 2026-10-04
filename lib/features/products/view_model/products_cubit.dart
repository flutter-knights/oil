import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/search_text.dart';
import '../data/products_repository.dart';
import '../model/product.dart';
import 'products_state.dart';

class ProductsCubit extends Cubit<ProductsState> {
  final ProductsRepository repository;
  StreamSubscription<Either<Failure, List<Product>>>? _subscription;
  List<Product> _all = const [];
  String _query = '';
  ProductWrite _write = ProductWrite.idle;
  Failure? _writeFailure;

  ProductsCubit({required this.repository}) : super(const ProductsLoading());

  void watch() {
    final previous = _subscription;
    _subscription = repository.watchAll().listen((result) {
      if (isClosed) return;
      result.fold((failure) => emit(ProductsError(failure: failure)), (
        products,
      ) {
        _all = products;
        _emitLoaded();
      });
    });
    previous?.cancel();
  }

  void search(String query) {
    _query = query;
    if (state is ProductsLoaded) _emitLoaded();
  }

  Future<void> stop(int id) =>
      _change(() => repository.stop(id), ProductWrite.stopped);

  Future<void> reactivate(int id) =>
      _change(() => repository.reactivate(id), ProductWrite.reactivated);

  Future<void> _change(
    Future<Either<Failure, Unit>> Function() write,
    ProductWrite done,
  ) async {
    _setWrite(ProductWrite.inProgress);
    final result = await write();
    if (isClosed) return;
    result.fold(
      (failure) => _setWrite(ProductWrite.failed, failure),
      (_) => _setWrite(done),
    );
  }

  void _setWrite(ProductWrite write, [Failure? failure]) {
    _write = write;
    _writeFailure = failure;
    _emitLoaded();
  }

  void _emitLoaded() {
    final query = SearchText.fold(_query);
    final matches = [
      for (final product in _all)
        if (SearchText.fold(
          '${product.name ?? ''} ${product.brand} ${product.grade}',
        ).contains(query))
          product,
    ];
    emit(
      ProductsLoaded(
        active: [
          for (final product in matches)
            if (!product.isStopped) product,
        ],
        stopped: [
          for (final product in matches)
            if (product.isStopped) product,
        ],
        query: _query,
        write: _write,
        writeFailure: _writeFailure,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
