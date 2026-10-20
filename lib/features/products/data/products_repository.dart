import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../../../core/utils/money.dart';
import '../model/product.dart';
import '../model/product_draft.dart';
import 'products_local_data_source.dart';

class ProductsRepository {
  final ProductsLocalDataSource local;

  const ProductsRepository({required this.local});

  Stream<Either<Failure, List<Product>>> watchAll() =>
      guardStream(local.watchAll);

  Future<Either<Failure, List<Product>>> getAll() => guard(local.getAll);

  Future<Either<Failure, int>> add(ProductDraft draft) =>
      guard(() => local.add(draft));

  Future<Either<Failure, Unit>> stop(int id) =>
      guard(() => local.stop(id).then((_) => unit));

  Future<Either<Failure, Unit>> reactivate(int id) =>
      guard(() => local.reactivate(id).then((_) => unit));

  Future<Either<Failure, Product?>> getById(int id) =>
      guard(() => local.getById(id));

  Future<Either<Failure, Unit>> update(int id, ProductDraft draft) =>
      guard(() => local.update(id, draft).then((_) => unit));

  Future<Either<Failure, Unit>> setStock(int id, StockLevel stock) =>
      guard(() => local.setStock(id, stock).then((_) => unit));

  Future<Either<Failure, Unit>> restock(
    int id, {
    required int addedSealed,
    required int addedLooseMl,
    required Money cost,
  }) => guard(
    () => local
        .restock(
          id,
          addedSealed: addedSealed,
          addedLooseMl: addedLooseMl,
          cost: cost,
        )
        .then((_) => unit),
  );
}
