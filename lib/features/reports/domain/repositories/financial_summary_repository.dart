import '../financial_summary.dart';

abstract class FinancialSummaryRepository {
  Future<FinancialSummary> getSummary({
    required DateTime startDate,
    required DateTime endDate,
  });
}
