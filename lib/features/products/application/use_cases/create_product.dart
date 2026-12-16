
import '../../domain/repositories/product_repository.dart';
import '../../domain/value_objects/product_draft.dart';

class CreateProduct {
  const CreateProduct(this._repository);

  final ProductRepository _repository;

  Future<String> call(ProductDraft draft) {
    return _repository.createProduct(draft);
  }
}
