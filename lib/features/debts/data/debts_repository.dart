import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../../../core/utils/money.dart';
import '../model/statement.dart';
import 'debts_local_data_source.dart';

class DebtsRepository {
  final DebtsLocalDataSource local;

  const DebtsRepository({required this.local});

  Stream<Either<Failure, List<Statement>>> watchDebtors() =>
      guardStream(local.watchDebtors);

  Future<Either<Failure, List<Statement>>> getStatements() =>
      guard(local.getStatements);

  Stream<Either<Failure, Statement>> watchStatement(int customerId) =>
      guardStream(() => local.watchStatement(customerId));

  Future<Either<Failure, List<int>>> addCollection(
    int customerId,
    Money amount, {
    int? saleId,
  }) => guard(() => local.addCollection(customerId, amount, saleId: saleId));

  Future<Either<Failure, Unit>> voidCollection(int paymentId) =>
      guard(() => local.voidCollection(paymentId).then((_) => unit));
}
