import '../../domain/financial_summary.dart';
import '../../domain/repositories/financial_summary_repository.dart';

final class GetFinancialSummary {
  const GetFinancialSummary(this._repository);

  final FinancialSummaryRepository _repository;

  Future<FinancialSummary> execute({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return _repository.getSummary(
      startDate: startDate,
      endDate: endDate,
    );
  }
}