import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/purchases/domain/errors/purchase_errors.dart';
import 'package:gestion_comercial/features/purchases/domain/value_objects/supplier_payment_draft.dart';

void main() {
  group('SupplierPaymentDraft', () {
    test('normaliza moneda, método y campos opcionales', () {
      final draft = SupplierPaymentDraft(
        purchaseId: 'purchase-1',
        amountMinorUnits: 12500,
        currencyCode: ' cup ',
        paymentDate: DateTime(2026, 12, 21),
        paymentMethod: '  Transferencia  ',
        reference: '  REF-001  ',
        notes: '  Pago inicial  ',
      );

      expect(draft.currencyCode, 'CUP');
      expect(draft.paymentMethod, 'Transferencia');
      expect(draft.reference, 'REF-001');
      expect(draft.notes, 'Pago inicial');
    });

    test('convierte referencia y notas vacías en null', () {
      final draft = SupplierPaymentDraft(
        purchaseId: 'purchase-1',
        amountMinorUnits: 100,
        currencyCode: 'USD',
        paymentDate: DateTime(2026, 12, 21),
        paymentMethod: 'Efectivo',
        reference: ' ',
        notes: '',
      );

      expect(draft.reference, isNull);
      expect(draft.notes, isNull);
    });

    test('rechaza importe no positivo', () {
      expect(
        () => SupplierPaymentDraft(
          purchaseId: 'purchase-1',
          amountMinorUnits: 0,
          currencyCode: 'USD',
          paymentDate: DateTime(2026, 12, 21),
          paymentMethod: 'Efectivo',
        ),
        throwsA(isA<InvalidSupplierPayment>()),
      );
    });

    test('rechaza método de pago vacío', () {
      expect(
        () => SupplierPaymentDraft(
          purchaseId: 'purchase-1',
          amountMinorUnits: 100,
          currencyCode: 'USD',
          paymentDate: DateTime(2026, 12, 21),
          paymentMethod: ' ',
        ),
        throwsA(isA<InvalidSupplierPayment>()),
      );
    });

    test('rechaza método de pago superior a 40 caracteres', () {
      expect(
        () => SupplierPaymentDraft(
          purchaseId: 'purchase-1',
          amountMinorUnits: 100,
          currencyCode: 'USD',
          paymentDate: DateTime(2026, 12, 21),
          paymentMethod: 'A' * 41,
        ),
        throwsA(isA<InvalidSupplierPayment>()),
      );
    });

    test('rechaza código de moneda inválido', () {
      expect(
        () => SupplierPaymentDraft(
          purchaseId: 'purchase-1',
          amountMinorUnits: 100,
          currencyCode: 'US',
          paymentDate: DateTime(2026, 12, 21),
          paymentMethod: 'Efectivo',
        ),
        throwsA(isA<InvalidSupplierPayment>()),
      );
    });
  });
}
