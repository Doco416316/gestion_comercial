import '../../../domain/repositories/sales_repository.dart';

class DeleteSaleDraft {
  const DeleteSaleDraft(this._repository);

  final SalesRepository _repository;

  Future<void> call(String saleId) {
    return _repository.deleteDraft(saleId);
  }
}
