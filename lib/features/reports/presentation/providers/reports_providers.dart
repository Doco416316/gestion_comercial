import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/database_provider.dart';
import '../../application/use_cases/get_financial_summary.dart';
import '../../application/use_cases/watch_sales_evolution.dart';
import '../../data/financial_summary_repository.dart' as data;
import '../../data/sales_evolution_repository.dart' as data;
import '../../domain/financial_summary.dart';
import '../../domain/repositories/financial_summary_repository.dart'
    as financial_domain;
import '../../domain/repositories/sales_evolution_repository.dart'
    as evolution_domain;
import '../../domain/sales_evolution.dart';

typedef FinancialSummaryDateRange = ({DateTime start, DateTime end});

typedef SalesEvolutionParameters = ({
  DateTime start,
  DateTime end,
  SalesEvolutionGranularity granularity,
});

final driftFinancialSummaryRepositoryProvider =
    Provider<data.FinancialSummaryRepository>((ref) {
      return data.FinancialSummaryRepository(ref.watch(appDatabaseProvider));
    });

final financialSummaryDomainRepositoryProvider =
    Provider<financial_domain.FinancialSummaryRepository>((ref) {
      return ref.watch(driftFinancialSummaryRepositoryProvider);
    });

final getFinancialSummaryUseCaseProvider = Provider<GetFinancialSummary>((ref) {
  return GetFinancialSummary(
    ref.watch(financialSummaryDomainRepositoryProvider),
  );
});

final driftSalesEvolutionRepositoryProvider =
    Provider<data.SalesEvolutionRepository>((ref) {
      return data.SalesEvolutionRepository(ref.watch(appDatabaseProvider));
    });

final salesEvolutionDomainRepositoryProvider =
    Provider<evolution_domain.SalesEvolutionRepository>((ref) {
      return ref.watch(driftSalesEvolutionRepositoryProvider);
    });

final watchSalesEvolutionUseCaseProvider = Provider<WatchSalesEvolution>((ref) {
  return WatchSalesEvolution(ref.watch(salesEvolutionDomainRepositoryProvider));
});

final financialSummaryProvider =
    FutureProvider.family<FinancialSummary, FinancialSummaryDateRange>((
      ref,
      range,
    ) {
      return ref
          .watch(getFinancialSummaryUseCaseProvider)
          .execute(startDate: range.start, endDate: range.end);
    });

final salesEvolutionProvider =
    StreamProvider.family<SalesEvolution, SalesEvolutionParameters>((
      ref,
      parameters,
    ) {
      return ref
          .watch(watchSalesEvolutionUseCaseProvider)
          .execute(
            startDate: parameters.start,
            endDate: parameters.end,
            granularity: parameters.granularity,
          );
    });
