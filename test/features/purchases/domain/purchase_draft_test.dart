import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/purchases/domain/errors/purchase_errors.dart';
import 'package:gestion_comercial/features/purchases/domain/value_objects/purchase_draft.dart';

void main() {
  group('PurchaseDraft', () {
    test('normaliza moneda y campos opcionales', () {
      final draft = PurchaseDraft(
        supplierId: 'supplier-1',
        purchaseDate: DateTime(2026, 12, 21),
        currencyCode: ' cup ',
        documentNumber: '  FAC-001  ',
        notes: '  Compra de prueba  ',
      );

      expect(draft.currencyCode, 'CUP');
      expect(draft.documentNumber, 'FAC-001');
      expect(draft.notes, 'Compra de prueba');
    });

    test('convierte campos opcionales vacíos en null', () {
      final draft = PurchaseDraft(
        supplierId: 'supplier-1',
        purchaseDate: DateTime(2026, 12, 21),
        currencyCode: 'USD',
        documentNumber: '   ',
        notes: '',
      );

      expect(draft.documentNumber, isNull);
      expect(draft.notes, isNull);
    });

    test('rechaza proveedor vacío', () {
      expect(
        () => PurchaseDraft(
          supplierId: '  ',
          purchaseDate: DateTime(2026, 12, 21),
          currencyCode: 'USD',
        ),
        throwsA(isA<InvalidPurchaseDraft>()),
      );
    });

    test('rechaza código de moneda inválido', () {
      expect(
        () => PurchaseDraft(
          supplierId: 'supplier-1',
          purchaseDate: DateTime(2026, 12, 21),
          currencyCode: 'US',
        ),
        throwsA(isA<InvalidPurchaseDraft>()),
      );
    });
  });
}
