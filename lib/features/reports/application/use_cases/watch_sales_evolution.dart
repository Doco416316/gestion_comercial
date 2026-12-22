import '../../domain/repositories/sales_evolution_repository.dart';
import '../../domain/sales_evolution.dart';

final class WatchSalesEvolution {
  const WatchSalesEvolution(this._repository);

  final SalesEvolutionRepository _repository;

  Stream<SalesEvolution> execute({
    required DateTime startDate,
    required DateTime endDate,
    required SalesEvolutionGranularity granularity,
  }) {
    return _repository.watchEvolution(
      startDate: startDate,
      endDate: endDate,
      granularity: granularity,
    );
  }
}
