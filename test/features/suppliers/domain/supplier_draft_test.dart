import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/suppliers/domain/errors/supplier_errors.dart';
import 'package:gestion_comercial/features/suppliers/domain/value_objects/supplier_draft.dart';

void main() {
  group('SupplierDraft', () {
    test('normaliza el nombre y los campos opcionales', () {
      final draft = SupplierDraft(
        name: '  Distribuidora Central  ',
        taxId: '  ABC123  ',
        phone: '  55512345  ',
        email: ' contacto@example.com ',
        address: ' Calle Principal 123 ',
        notes: ' Proveedor habitual ',
      );

      expect(draft.name, 'Distribuidora Central');
      expect(draft.taxId, 'ABC123');
      expect(draft.phone, '55512345');
      expect(draft.email, 'contacto@example.com');
      expect(draft.address, 'Calle Principal 123');
      expect(draft.notes, 'Proveedor habitual');
    });

    test('convierte campos opcionales vacíos en null', () {
      final draft = SupplierDraft(
        name: 'Proveedor de prueba',
        taxId: ' ',
        phone: '',
        email: '   ',
        address: '',
        notes: '  ',
      );

      expect(draft.taxId, isNull);
      expect(draft.phone, isNull);
      expect(draft.email, isNull);
      expect(draft.address, isNull);
      expect(draft.notes, isNull);
    });

    test('permite crear un proveedor solamente con nombre', () {
      final draft = SupplierDraft(name: 'Proveedor independiente');

      expect(draft.name, 'Proveedor independiente');
      expect(draft.taxId, isNull);
      expect(draft.phone, isNull);
      expect(draft.email, isNull);
      expect(draft.address, isNull);
      expect(draft.notes, isNull);
    });

    test('rechaza nombres vacíos', () {
      expect(
        () => SupplierDraft(name: '   '),
        throwsA(isA<InvalidSupplierName>()),
      );
    });

    test('rechaza nombres superiores a 150 caracteres', () {
      expect(
        () => SupplierDraft(name: 'A' * 151),
        throwsA(isA<InvalidSupplierName>()),
      );
    });

    test('acepta nombres de exactamente 150 caracteres', () {
      final draft = SupplierDraft(name: 'A' * 150);

      expect(draft.name.length, 150);
    });
  });
}
