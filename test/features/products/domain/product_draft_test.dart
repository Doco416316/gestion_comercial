
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/products/domain/errors/product_errors.dart';
import 'package:gestion_comercial/features/products/domain/value_objects/product_draft.dart';

void main() {
  group('ProductDraft', () {
    test('normaliza SKU, nombre, unidad y textos opcionales', () {
      final draft = ProductDraft(
        sku: '  sku-100  ',
        name: '  Producto de prueba  ',
        description: '  Descripción  ',
        category: '  General  ',
        unit: '  caja  ',
      );

      expect(draft.sku, 'SKU-100');
      expect(draft.name, 'Producto de prueba');
      expect(draft.description, 'Descripción');
      expect(draft.category, 'General');
      expect(draft.unit, 'caja');
    });

    test('convierte textos opcionales vacíos en null', () {
      final draft = ProductDraft(
        sku: 'SKU-100',
        name: 'Producto',
        description: '   ',
        category: '',
      );

      expect(draft.description, isNull);
      expect(draft.category, isNull);
    });

    test('usa los valores predeterminados', () {
      final draft = ProductDraft(
        sku: 'SKU-100',
        name: 'Producto',
      );

      expect(draft.unit, 'unidad');
      expect(draft.trackInventory, isTrue);
    });

    test('acepta SKU de 40 caracteres', () {
      final draft = ProductDraft(
        sku: 'A' * 40,
        name: 'Producto',
      );

      expect(draft.sku.length, 40);
    });

    test('rechaza SKU vacío', () {
      expect(
        () => ProductDraft(sku: '   ', name: 'Producto'),
        throwsA(isA<InvalidProductSku>()),
      );
    });

    test('rechaza SKU superior a 40 caracteres', () {
      expect(
        () => ProductDraft(sku: 'A' * 41, name: 'Producto'),
        throwsA(isA<InvalidProductSku>()),
      );
    });

    test('acepta nombre de 120 caracteres', () {
      final draft = ProductDraft(
        sku: 'SKU-100',
        name: 'N' * 120,
      );

      expect(draft.name.length, 120);
    });

    test('rechaza nombre vacío', () {
      expect(
        () => ProductDraft(sku: 'SKU-100', name: '   '),
        throwsA(isA<InvalidProductName>()),
      );
    });

    test('rechaza nombre superior a 120 caracteres', () {
      expect(
        () => ProductDraft(sku: 'SKU-100', name: 'N' * 121),
        throwsA(isA<InvalidProductName>()),
      );
    });

    test('rechaza unidad vacía', () {
      expect(
        () => ProductDraft(
          sku: 'SKU-100',
          name: 'Producto',
          unit: '   ',
        ),
        throwsA(isA<InvalidProductUnit>()),
      );
    });

    test('permite desactivar el seguimiento de inventario', () {
      final draft = ProductDraft(
        sku: 'SKU-100',
        name: 'Producto',
        trackInventory: false,
      );

      expect(draft.trackInventory, isFalse);
    });
  });
}
