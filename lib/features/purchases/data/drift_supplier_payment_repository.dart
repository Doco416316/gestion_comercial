import 'package:gestion_comercial/core/database/app_database.dart';

import '../domain/entities/supplier_payment.dart' as domain_payment;
import '../domain/repositories/supplier_payment_repository.dart' as domain;
import '../domain/value_objects/supplier_payment_draft.dart';
import 'mappers/supplier_payment_mapper.dart';
import 'supplier_payment_repository.dart' as legacy;

final class DriftSupplierPaymentRepository
    implements domain.SupplierPaymentRepository {
  DriftSupplierPaymentRepository(AppDatabase database)
    : _repository = legacy.SupplierPaymentRepository(database);

  final legacy.SupplierPaymentRepository _repository;

  @override
  Future<String> registerPayment(SupplierPaymentDraft draft) {
    return _repository.registerPayment(
      purchaseId: draft.purchaseId,
      amountMinorUnits: draft.amountMinorUnits,
      currencyCode: draft.currencyCode,
      paymentDate: draft.paymentDate,
      paymentMethod: draft.paymentMethod,
      reference: draft.reference,
      notes: draft.notes,
    );
  }

  @override
  Stream<List<domain_payment.SupplierPayment>> watchByPurchase(
    String purchaseId,
  ) {
    return _repository
        .watchByPurchase(purchaseId)
        .map(
          (rows) =>
              rows.map(SupplierPaymentMapper.fromDrift).toList(growable: false),
        );
  }

  @override
  Future<List<domain_payment.SupplierPayment>> getByPurchase(
    String purchaseId,
  ) async {
    final rows = await _repository.getByPurchase(purchaseId);

    return rows.map(SupplierPaymentMapper.fromDrift).toList(growable: false);
  }

  @override
  Future<int> getPaidAmount(String purchaseId) {
    return _repository.getPaidAmount(purchaseId);
  }

  @override
  Future<int> getOutstandingBalance(String purchaseId) {
    return _repository.getOutstandingBalance(purchaseId);
  }
}
