import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/reports/application/use_cases/get_financial_summary.dart';
import 'package:gestion_comercial/features/reports/application/use_cases/watch_sales_evolution.dart';
import 'package:gestion_comercial/features/reports/domain/financial_summary.dart';
import 'package:gestion_comercial/features/reports/domain/repositories/financial_summary_repository.dart';
import 'package:gestion_comercial/features/reports/domain/repositories/sales_evolution_repository.dart';
import 'package:gestion_comercial/features/reports/domain/sales_evolution.dart';

void main() {
  late FakeFinancialSummaryRepository financialRepository;
  late FakeSalesEvolutionRepository evolutionRepository;

  final startDate = DateTime(2026, 12, 1);
  final endDate = DateTime(2026, 12, 17);

  setUp(() {
    financialRepository = FakeFinancialSummaryRepository();
    evolutionRepository = FakeSalesEvolutionRepository();
  });

  group('GetFinancialSummary', () {
    test(
      'delegates the date range and returns the repository result',
      () async {
        final useCase = GetFinancialSummary(financialRepository);

        final result = await useCase.execute(
          startDate: startDate,
          endDate: endDate,
        );

        expect(financialRepository.calls, 1);
        expect(financialRepository.lastStartDate, startDate);
        expect(financialRepository.lastEndDate, endDate);
        expect(result, same(financialRepository.summaryToReturn));
      },
    );
  });

  group('WatchSalesEvolution', () {
    test(
      'delegates dates and granularity and returns the repository result',
      () async {
        final useCase = WatchSalesEvolution(evolutionRepository);

        final result = await useCase
            .execute(
              startDate: startDate,
              endDate: endDate,
              granularity: SalesEvolutionGranularity.week,
            )
            .first;

        expect(evolutionRepository.calls, 1);
        expect(evolutionRepository.lastStartDate, startDate);
        expect(evolutionRepository.lastEndDate, endDate);
        expect(
          evolutionRepository.lastGranularity,
          SalesEvolutionGranularity.week,
        );
        expect(result, same(evolutionRepository.evolutionToReturn));
      },
    );
  });
}

class FakeFinancialSummaryRepository implements FinancialSummaryRepository {
  int calls = 0;
  DateTime? lastStartDate;
  DateTime? lastEndDate;

  final FinancialSummary summaryToReturn = FinancialSummary(
    startDate: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 17),
    baseCurrencyCode: 'CUP',
    baseCurrencySymbol: '₱',
    baseCurrencyDecimalDigits: 2,
    confirmedSalesCount: 3,
    salesTotalBaseMinorUnits: 30000,
    confirmedPurchasesCount: 1,
    purchasesTotalBaseMinorUnits: 10000,
    collectionsBaseMinorUnits: 20000,
    refundsBaseMinorUnits: 1000,
    supplierPaymentsBaseMinorUnits: 5000,
  );

  @override
  Future<FinancialSummary> getSummary({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    calls++;
    lastStartDate = startDate;
    lastEndDate = endDate;
    return summaryToReturn;
  }
}

class FakeSalesEvolutionRepository implements SalesEvolutionRepository {
  int calls = 0;
  DateTime? lastStartDate;
  DateTime? lastEndDate;
  SalesEvolutionGranularity? lastGranularity;

  final SalesEvolution evolutionToReturn = SalesEvolution(
    startDate: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 17),
    baseCurrencyCode: 'CUP',
    baseCurrencySymbol: '₱',
    baseCurrencyDecimalDigits: 2,
    granularity: SalesEvolutionGranularity.week,
    points: [
      SalesEvolutionPoint(
        periodStart: DateTime(2026, 11, 30),
        salesCount: 2,
        totalBaseMinorUnits: 20000,
      ),
    ],
  );

  @override
  Stream<SalesEvolution> watchEvolution({
    required DateTime startDate,
    required DateTime endDate,
    required SalesEvolutionGranularity granularity,
  }) {
    calls++;
    lastStartDate = startDate;
    lastEndDate = endDate;
    lastGranularity = granularity;
    return Stream.value(evolutionToReturn);
  }
}
