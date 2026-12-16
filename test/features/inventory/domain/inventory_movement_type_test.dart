
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/inventory/domain/enums/inventory_movement_type.dart';

void main() {
  group('InventoryMovementType', () {
    test('define exactamente los seis tipos persistidos', () {
      expect(
        InventoryMovementType.values.map((type) => type.databaseValue),
        [
          'entry',
          'exit',
          'positive_adjustment',
          'negative_adjustment',
          'customer_return',
          'supplier_return',
        ],
      );
    });

    group('fromDatabaseValue', () {
      test('reconoce todos los valores persistidos', () {
        for (final type in InventoryMovementType.values) {
          expect(
            InventoryMovementType.fromDatabaseValue(type.databaseValue),
            type,
          );
        }
      });

      test('devuelve null para valores desconocidos', () {
        expect(
          InventoryMovementType.fromDatabaseValue('unknown'),
          isNull,
        );
      });

      test('no modifica ni normaliza valores desconocidos', () {
        expect(
          InventoryMovementType.fromDatabaseValue(' ENTRY '),
          isNull,
        );
        expect(
          InventoryMovementType.fromDatabaseValue('ENTRY'),
          isNull,
        );
      });
    });

    group('increasesStock', () {
      test('identifica los movimientos que aumentan existencias', () {
        const increasingTypes = {
          InventoryMovementType.entry,
          InventoryMovementType.positiveAdjustment,
          InventoryMovementType.customerReturn,
        };

        for (final type in InventoryMovementType.values) {
          expect(
            type.increasesStock,
            increasingTypes.contains(type),
            reason: 'Tipo: ${type.databaseValue}',
          );
        }
      });
    });

    group('inverse', () {
      test('devuelve el tipo compensatorio correspondiente', () {
        const expectedInverses = {
          InventoryMovementType.entry: InventoryMovementType.exit,
          InventoryMovementType.exit: InventoryMovementType.entry,
          InventoryMovementType.positiveAdjustment:
              InventoryMovementType.negativeAdjustment,
          InventoryMovementType.negativeAdjustment:
              InventoryMovementType.positiveAdjustment,
          InventoryMovementType.customerReturn:
              InventoryMovementType.supplierReturn,
          InventoryMovementType.supplierReturn:
              InventoryMovementType.customerReturn,
        };

        for (final type in InventoryMovementType.values) {
          expect(
            type.inverse,
            expectedInverses[type],
            reason: 'Tipo: ${type.databaseValue}',
          );
        }
      });

      test('aplicar dos veces la inversión devuelve el tipo original', () {
        for (final type in InventoryMovementType.values) {
          expect(type.inverse.inverse, type);
        }
      });

      test('el tipo inverso tiene efecto contrario sobre las existencias', () {
        for (final type in InventoryMovementType.values) {
          expect(
            type.inverse.increasesStock,
            isNot(type.increasesStock),
            reason: 'Tipo: ${type.databaseValue}',
          );
        }
      });
    });
  });
}
