import '../../../domain/repositories/sales_repository.dart';

class RemoveSaleDetail {
  const RemoveSaleDetail(this._repository);

  final SalesRepository _repository;

  Future<void> call({
    required String saleId,
    required String detailId,
  }) {
    return _repository.removeDetail(
      saleId: saleId,
      detailId: detailId,
    );
  }
}