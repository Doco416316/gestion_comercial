
import '../../domain/repositories/product_repository.dart';
import '../../domain/value_objects/product_draft.dart';

class UpdateProduct {
  const UpdateProduct(this._repository);

  final ProductRepository _repository;

  Future<void> call({
    required String id,
    required ProductDraft draft,
  }) {
    return _repository.updateProduct(
      id: id,
      draft: draft,
    );
  }
}
