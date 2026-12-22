import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/purchases/domain/enums/purchase_status.dart';

void main() {
  group('PurchaseStatus', () {
    test('mantiene los valores almacenados en la base de datos', () {
      expect(PurchaseStatus.draft.databaseValue, 'draft');
      expect(PurchaseStatus.confirmed.databaseValue, 'confirmed');
      expect(PurchaseStatus.cancelled.databaseValue, 'cancelled');
    });

    test('convierte valores almacenados a estados de dominio', () {
      expect(PurchaseStatus.fromDatabase('draft'), PurchaseStatus.draft);
      expect(
        PurchaseStatus.fromDatabase('confirmed'),
        PurchaseStatus.confirmed,
      );
      expect(
        PurchaseStatus.fromDatabase('cancelled'),
        PurchaseStatus.cancelled,
      );
    });

    test('rechaza estados desconocidos', () {
      expect(
        () => PurchaseStatus.fromDatabase('unknown'),
        throwsArgumentError,
      );
    });
  });
}