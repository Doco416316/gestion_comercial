import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_comercial/features/customers/domain/enums/customer_type.dart';
import 'package:gestion_comercial/features/customers/domain/errors/customer_errors.dart';
import 'package:gestion_comercial/features/customers/domain/value_objects/customer_draft.dart';

void main() {
  group('CustomerDraft', () {
    test('rechaza un nombre vacío', () {
      expect(
        () => CustomerDraft(
          customerType: CustomerType.individual,
          name: '   ',
        ),
        throwsA(isA<InvalidCustomerName>()),
      );
    });

    test('rechaza un nombre superior a 150 caracteres', () {
      expect(
        () => CustomerDraft(
          customerType: CustomerType.individual,
          name: 'A' * 151,
        ),
        throwsA(isA<InvalidCustomerName>()),
      );
    });

    test('acepta un nombre de exactamente 150 caracteres', () {
      final draft = CustomerDraft(
        customerType: CustomerType.individual,
        name: 'A' * 150,
      );

      expect(draft.name, hasLength(150));
    });

    test('rechaza un documento con tipo pero sin número', () {
      expect(
        () => CustomerDraft(
          customerType: CustomerType.individual,
          name: 'Cliente',
          documentType: 'CI',
        ),
        throwsA(isA<IncompleteCustomerDocument>()),
      );
    });

    test('rechaza un documento con número pero sin tipo', () {
      expect(
        () => CustomerDraft(
          customerType: CustomerType.individual,
          name: 'Cliente',
          documentNumber: '123456',
        ),
        throwsA(isA<IncompleteCustomerDocument>()),
      );
    });

    test('permite crear un cliente sin documento', () {
      final draft = CustomerDraft(
        customerType: CustomerType.individual,
        name: 'Cliente',
      );

      expect(draft.documentType, isNull);
      expect(draft.documentNumber, isNull);
    });

    test('normaliza los campos opcionales vacíos como null', () {
      final draft = CustomerDraft(
        customerType: CustomerType.individual,
        name: ' Cliente ',
        commercialName: '   ',
        phone: '',
        email: ' ',
        address: '',
        notes: '  ',
      );

      expect(draft.name, 'Cliente');
      expect(draft.commercialName, isNull);
      expect(draft.phone, isNull);
      expect(draft.email, isNull);
      expect(draft.address, isNull);
      expect(draft.notes, isNull);
    });
  });
}