import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_comercial/features/customers/application/use_cases/create_customer.dart';
import 'package:gestion_comercial/features/customers/application/use_cases/get_customer_by_id.dart';
import 'package:gestion_comercial/features/customers/application/use_cases/get_customers.dart';
import 'package:gestion_comercial/features/customers/application/use_cases/set_customer_active.dart';
import 'package:gestion_comercial/features/customers/application/use_cases/update_customer.dart';
import 'package:gestion_comercial/features/customers/domain/entities/customer.dart';
import 'package:gestion_comercial/features/customers/domain/enums/customer_type.dart';
import 'package:gestion_comercial/features/customers/domain/repositories/customer_repository.dart';
import 'package:gestion_comercial/features/customers/domain/value_objects/customer_draft.dart';
import 'package:gestion_comercial/features/customers/domain/value_objects/customer_page.dart';
import 'package:gestion_comercial/features/customers/domain/value_objects/customer_query.dart';

void main() {
  late _FakeCustomerRepository repository;
  late Customer customer;
  late CustomerDraft draft;

  setUp(() {
    repository = _FakeCustomerRepository();
    customer = Customer(
      id: 'customer-1',
      customerType: CustomerType.individual,
      name: 'Ana Pérez',
      isActive: true,
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
    );
    draft = CustomerDraft(
      customerType: CustomerType.individual,
      name: 'Ana Pérez',
    );
    repository.customer = customer;
  });

  group('CreateCustomer', () {
    test('delegates the draft and returns the created customer', () async {
      final useCase = CreateCustomer(repository);

      final result = await useCase.execute(draft);

      expect(repository.createdDraft, same(draft));
      expect(result, same(customer));
    });
  });

  group('UpdateCustomer', () {
    test(
      'delegates the id and draft and returns the updated customer',
      () async {
        final useCase = UpdateCustomer(repository);

        final result = await useCase.execute('customer-1', draft);

        expect(repository.updatedId, 'customer-1');
        expect(repository.updatedDraft, same(draft));
        expect(result, same(customer));
      },
    );
  });

  group('GetCustomerById', () {
    test('returns the customer found by the repository', () async {
      final useCase = GetCustomerById(repository);

      final result = await useCase.execute('customer-1');

      expect(repository.foundId, 'customer-1');
      expect(result, same(customer));
    });

    test('preserves a not-found result', () async {
      repository.customer = null;
      final useCase = GetCustomerById(repository);

      final result = await useCase.execute('missing');

      expect(result, isNull);
    });
  });

  group('GetCustomers', () {
    test('delegates the query and returns the requested page', () async {
      final query = CustomerQuery(searchText: 'Ana', page: 2, pageSize: 10);
      final expectedPage = CustomerPage(
        items: [customer],
        page: 2,
        pageSize: 10,
        totalItems: 11,
      );
      repository.customerPage = expectedPage;
      final useCase = GetCustomers(repository);

      final result = await useCase.execute(query);

      expect(repository.receivedQuery, same(query));
      expect(result, same(expectedPage));
    });
  });

  group('SetCustomerActive', () {
    test('delegates the requested active state', () async {
      final useCase = SetCustomerActive(repository);

      final result = await useCase.execute('customer-1', active: false);

      expect(repository.statusId, 'customer-1');
      expect(repository.statusValue, isFalse);
      expect(result, same(customer));
    });
  });
}

final class _FakeCustomerRepository implements CustomerRepository {
  Customer? customer;
  CustomerPage? customerPage;

  CustomerDraft? createdDraft;
  String? updatedId;
  CustomerDraft? updatedDraft;
  String? foundId;
  CustomerQuery? receivedQuery;
  String? statusId;
  bool? statusValue;

  @override
  Future<Customer> create(CustomerDraft draft) async {
    createdDraft = draft;
    return customer!;
  }

  @override
  Future<Customer> update(String id, CustomerDraft draft) async {
    updatedId = id;
    updatedDraft = draft;
    return customer!;
  }

  @override
  Future<Customer?> findById(String id) async {
    foundId = id;
    return customer;
  }

  @override
  Future<CustomerPage> getAll(CustomerQuery query) async {
    receivedQuery = query;
    return customerPage ??
        CustomerPage(
          items: [],
          page: query.page,
          pageSize: query.pageSize,
          totalItems: 0,
        );
  }

  @override
  Future<Customer> setActive(String id, bool active) async {
    statusId = id;
    statusValue = active;
    return customer!;
  }
}
