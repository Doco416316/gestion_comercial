import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/purchases/domain/errors/purchase_errors.dart';
import 'package:gestion_comercial/features/purchases/domain/purchase_calculation_service.dart';
import 'package:gestion_comercial/features/purchases/domain/value_objects/purchase_detail_draft.dart';

void main() {
  group('PurchaseDetailDraft', () {
    test('conserva cantidades, costos y ajustes', () {
      const draft = PurchaseDetailDraft(
        productId: 'product-1',
        quantityMilliUnits: 2500,
        unitCostMinorUnits: 1250,
        discount: PurchaseAdjustmentInput.fixed(100),
        tax: PurchaseAdjustmentInput.fixed(50),
      );

      expect(draft.productId, 'product-1');
      expect(draft.quantityMilliUnits, 2500);
      expect(draft.unitCostMinorUnits, 1250);
      expect(draft.discount.fixedMinorUnits, 100);
      expect(draft.tax.fixedMinorUnits, 50);
      expect(() => draft.validate(), returnsNormally);
    });

    test('acepta ajustes porcentuales', () {
      final draft = PurchaseDetailDraft(
        productId: 'product-1',
        quantityMilliUnits: 1000,
        unitCostMinorUnits: 1000,
        discount: PurchaseAdjustmentInput.percentage(
          Decimal.fromInt(10),
        ),
      );

      expect(draft.discount.type, PurchaseAdjustmentType.percentage);
      expect(draft.discount.percentage, Decimal.fromInt(10));
      expect(() => draft.validate(), returnsNormally);
    });

    test('rechaza producto vacío', () {
      const draft = PurchaseDetailDraft(
        productId: ' ',
        quantityMilliUnits: 1000,
        unitCostMinorUnits: 1000,
      );

      expect(
        () => draft.validate(),
        throwsA(isA<InvalidPurchaseDetail>()),
      );
    });

    test('rechaza cantidad no positiva', () {
      const draft = PurchaseDetailDraft(
        productId: 'product-1',
        quantityMilliUnits: 0,
        unitCostMinorUnits: 1000,
      );

      expect(
        () => draft.validate(),
        throwsA(isA<InvalidPurchaseDetail>()),
      );
    });

    test('rechaza costo negativo', () {
      const draft = PurchaseDetailDraft(
        productId: 'product-1',
        quantityMilliUnits: 1000,
        unitCostMinorUnits: -1,
      );

      expect(
        () => draft.validate(),
        throwsA(isA<InvalidPurchaseDetail>()),
      );
    });
  });
}