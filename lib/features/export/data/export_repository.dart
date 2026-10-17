import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../../sales/model/profit.dart';
import '../model/export_data.dart';
import 'export_local_data_source.dart';

class ExportRepository {
  final ExportLocalDataSource local;

  const ExportRepository({required this.local});

  Future<Either<Failure, SalesExport>> getSales(DateTime month) => guard(
    () async => SalesExport(month: month, sales: await local.getSales(month)),
  );

  Future<Either<Failure, ProfitsExport>> getProfits(DateTime month) => guard(
    () async => ProfitsExport(
      month: month,
      profit: Profit(
        sales: await local.getSales(month),
        expenses: await local.getExpenses(month),
      ),
    ),
  );
}
