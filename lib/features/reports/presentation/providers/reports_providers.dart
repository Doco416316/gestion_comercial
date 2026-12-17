import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/database_provider.dart';
import '../../data/financial_summary_repository.dart';
import '../../data/sales_evolution_repository.dart';
import '../../domain/financial_summary.dart';
import '../../domain/sales_evolution.dart';

typedef FinancialSummaryDateRange = ({DateTime start, DateTime end});

typedef SalesEvolutionParameters = ({
  DateTime start,
  DateTime end,
  SalesEvolutionGranularity granularity,
});

final financialSummaryRepositoryProvider = Provider<FinancialSummaryRepository>(
  (ref) {
    return FinancialSummaryRepository(ref.watch(appDatabaseProvider));
  },
);

final financialSummaryProvider =
    FutureProvider.family<FinancialSummary, FinancialSummaryDateRange>((
      ref,
      range,
    ) {
      return ref
          .watch(financialSummaryRepositoryProvider)
          .getSummary(startDate: range.start, endDate: range.end);
    });

final salesEvolutionRepositoryProvider = Provider<SalesEvolutionRepository>((
  ref,
) {
  return SalesEvolutionRepository(ref.watch(appDatabaseProvider));
});

final salesEvolutionProvider =
    StreamProvider.family<SalesEvolution, SalesEvolutionParameters>((
      ref,
      parameters,
    ) {
      return ref
          .watch(salesEvolutionRepositoryProvider)
          .watchEvolution(
            startDate: parameters.start,
            endDate: parameters.end,
            granularity: parameters.granularity,
          );
    });
