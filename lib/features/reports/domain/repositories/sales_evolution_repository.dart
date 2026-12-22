import '../sales_evolution.dart';

abstract class SalesEvolutionRepository {
  Stream<SalesEvolution> watchEvolution({
    required DateTime startDate,
    required DateTime endDate,
    required SalesEvolutionGranularity granularity,
  });
}
