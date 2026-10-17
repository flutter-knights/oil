import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../debts/data/debts_repository.dart';
import '../../products/data/products_repository.dart';
import '../../products/model/product.dart';
import '../data/export_repository.dart';
import '../model/export_data.dart';
import '../model/export_kind.dart';
import 'export_state.dart';

class ExportCubit extends Cubit<ExportState> {
  final ExportRepository repository;
  final ProductsRepository productsRepository;
  final DebtsRepository debtsRepository;
  final DateTime Function() now;

  ExportCubit({
    required this.repository,
    required this.productsRepository,
    required this.debtsRepository,
    this.now = DateTime.now,
  }) : super(const ExportState());

  Future<void> export(ExportKind kind) async {
    if (state.isBusy) return;
    emit(ExportState(status: ExportStatus.inProgress, kind: kind));
    final result = await _load(kind);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => ExportState(
          status: ExportStatus.failed,
          kind: kind,
          failure: failure,
        ),
        (data) =>
            ExportState(status: ExportStatus.ready, kind: kind, data: data),
      ),
    );
  }

  void done() => emit(const ExportState());

  Future<Either<Failure, ExportData>> _load(ExportKind kind) async {
    final clock = now();
    final today = DateTime(clock.year, clock.month, clock.day);
    final month = DateTime(clock.year, clock.month);
    return switch (kind) {
      ExportKind.stock => (await productsRepository.getAll()).map(
        (products) => StockExport(
          day: today,
          products: [
            for (final product in products)
              if (!product.isStopped && !product.usedOil) product,
          ],
        ),
      ),
      ExportKind.shortages => (await productsRepository.getAll()).map(
        (products) =>
            ShortagesExport(day: today, products: runningLow(products)),
      ),
      ExportKind.customers => (await debtsRepository.getStatements()).map(
        (customers) => CustomersExport(day: today, customers: customers),
      ),
      ExportKind.sales => await repository.getSales(month),
      ExportKind.profits => await repository.getProfits(month),
    };
  }
}
