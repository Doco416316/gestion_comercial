import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/purchases/domain/errors/purchase_errors.dart';
import 'package:gestion_comercial/features/purchases/domain/value_objects/purchase_receipt_line_input.dart';

void main() {
  group('PurchaseReceiptLineInput', () {
    test('conserva identificador y cantidad recibida', () {
      const input = PurchaseReceiptLineInput(
        purchaseDetailId: 'detail-1',
        quantityMilliUnits: 1500,
      );

      expect(input.purchaseDetailId, 'detail-1');
      expect(input.quantityMilliUnits, 1500);
      expect(() => input.validate(), returnsNormally);
    });

    test('rechaza identificador vacío', () {
      const input = PurchaseReceiptLineInput(
        purchaseDetailId: ' ',
        quantityMilliUnits: 1000,
      );

      expect(
        input.validate,
        throwsA(isA<InvalidPurchaseReceipt>()),
      );
    });

    test('rechaza cantidad no positiva', () {
      const input = PurchaseReceiptLineInput(
        purchaseDetailId: 'detail-1',
        quantityMilliUnits: 0,
      );

      expect(
        input.validate,
        throwsA(isA<InvalidPurchaseReceipt>()),
      );
    });
  });
}