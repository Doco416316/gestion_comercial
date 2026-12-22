import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/details/add_purchase_detail.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/details/remove_purchase_detail.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/details/update_purchase_detail.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/drafts/create_purchase_draft.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/drafts/recalculate_purchase_draft.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/drafts/update_purchase_draft.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/lifecycle/cancel_purchase.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/lifecycle/confirm_purchase.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/lifecycle/delete_purchase_draft.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/payments/get_outstanding_balance.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/payments/get_paid_amount.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/payments/get_supplier_payments.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/payments/register_supplier_payment.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/payments/watch_supplier_payments.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/queries/get_purchase.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/queries/get_purchase_details.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/queries/watch_purchase_details.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/queries/watch_purchases.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/queries/watch_purchases_by_status.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/receipts/create_purchase_receipt.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/receipts/get_purchase_receipt_details.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/receipts/get_purchase_receipts.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/receipts/get_received_quantities.dart';
import 'package:gestion_comercial/features/purchases/application/use_cases/receipts/watch_purchase_receipts.dart';
import 'package:gestion_comercial/features/purchases/domain/entities/purchase.dart';
import 'package:gestion_comercial/features/purchases/domain/entities/purchase_detail.dart';
import 'package:gestion_comercial/features/purchases/domain/entities/purchase_receipt.dart';
import 'package:gestion_comercial/features/purchases/domain/entities/purchase_receipt_detail.dart';
import 'package:gestion_comercial/features/purchases/domain/entities/supplier_payment.dart';
import 'package:gestion_comercial/features/purchases/domain/enums/purchase_status.dart';
import 'package:gestion_comercial/features/purchases/domain/purchase_calculation_service.dart';
import 'package:gestion_comercial/features/purchases/domain/repositories/purchase_receipt_repository.dart';
import 'package:gestion_comercial/features/purchases/domain/repositories/purchase_repository.dart';
import 'package:gestion_comercial/features/purchases/domain/repositories/supplier_payment_repository.dart';
import 'package:gestion_comercial/features/purchases/domain/value_objects/purchase_detail_draft.dart';
import 'package:gestion_comercial/features/purchases/domain/value_objects/purchase_draft.dart';
import 'package:gestion_comercial/features/purchases/domain/value_objects/purchase_receipt_line_input.dart';
import 'package:gestion_comercial/features/purchases/domain/value_objects/supplier_payment_draft.dart';

void main() {
  late FakePurchaseRepository purchaseRepository;
  late FakePurchaseReceiptRepository receiptRepository;
  late FakeSupplierPaymentRepository paymentRepository;

  final date = DateTime(2026, 12, 22);

  final purchase = Purchase(
    id: 'purchase-1',
    supplierId: 'supplier-1',
    documentNumber: 'PUR-001',
    purchaseDate: date,
    currencyCode: 'USD',
    exchangeRateToBaseSnapshot: '1',
    subtotalMinorUnits: 10000,
    discountMinorUnits: 0,
    taxMinorUnits: 0,
    totalMinorUnits: 10000,
    status: PurchaseStatus.draft,
    createdAt: date,
  );

  final detail = PurchaseDetail(
    id: 'detail-1',
    purchaseId: 'purchase-1',
    productId: 'product-1',
    skuSnapshot: 'SKU-001',
    productNameSnapshot: 'Producto de prueba',
    unitSnapshot: 'unidad',
    quantityMilliUnits: 2000,
    unitCostMinorUnits: 5000,
    discountMinorUnits: 0,
    discountType: PurchaseAdjustmentType.fixed,
    taxMinorUnits: 0,
    taxType: PurchaseAdjustmentType.fixed,
    totalMinorUnits: 10000,
  );

  final receipt = PurchaseReceipt(
    id: 'receipt-1',
    purchaseId: 'purchase-1',
    receivedAt: date,
    reference: 'REC-001',
    createdAt: date,
  );

  final receiptDetail = PurchaseReceiptDetail(
    id: 'receipt-detail-1',
    receiptId: 'receipt-1',
    purchaseDetailId: 'detail-1',
    quantityMilliUnits: 1000,
    inventoryMovementId: 'movement-1',
  );

  final payment = SupplierPayment(
    id: 'payment-1',
    purchaseId: 'purchase-1',
    amountMinorUnits: 2500,
    currencyCode: 'USD',
    exchangeRateToBaseSnapshot: '1',
    appliedAmountMinorUnits: 2500,
    paymentDate: date,
    paymentMethod: 'cash',
    reference: 'PAY-001',
    createdAt: date,
  );

  final calculation = PurchaseCalculationResult(
    subtotalMinorUnits: 10000,
    discountMinorUnits: 0,
    taxMinorUnits: 0,
    totalMinorUnits: 10000,
    lines: const [],
  );

  final draft = PurchaseDraft(
    supplierId: 'supplier-1',
    purchaseDate: date,
    currencyCode: 'USD',
    documentNumber: 'PUR-001',
    notes: 'Compra de prueba',
  );

  const detailDraft = PurchaseDetailDraft(
    productId: 'product-1',
    quantityMilliUnits: 2000,
    unitCostMinorUnits: 5000,
  );

  const receiptLine = PurchaseReceiptLineInput(
    purchaseDetailId: 'detail-1',
    quantityMilliUnits: 1000,
  );

  final paymentDraft = SupplierPaymentDraft(
    purchaseId: 'purchase-1',
    amountMinorUnits: 2500,
    currencyCode: 'USD',
    paymentDate: date,
    paymentMethod: 'cash',
    reference: 'PAY-001',
    notes: 'Abono de prueba',
  );

  setUp(() {
    purchaseRepository = FakePurchaseRepository(
      purchase: purchase,
      detail: detail,
      calculation: calculation,
    );

    receiptRepository = FakePurchaseReceiptRepository(
      receipt: receipt,
      detail: receiptDetail,
    );

    paymentRepository = FakeSupplierPaymentRepository(payment: payment);
  });

  group('WatchPurchases', () {
    test('observa todas las compras', () async {
      final result = await WatchPurchases(purchaseRepository).call().first;

      expect(result, [purchase]);
      expect(purchaseRepository.calls['watchAll'], isTrue);
    });
  });

  group('WatchPurchasesByStatus', () {
    test('delega el estado solicitado', () async {
      final result = await WatchPurchasesByStatus(purchaseRepository)
          .call(PurchaseStatus.draft)
          .first;

      expect(result, [purchase]);
      expect(
        purchaseRepository.calls['watchByStatus'],
        PurchaseStatus.draft,
      );
    });
  });

  group('GetPurchase', () {
    test('busca una compra por identificador', () async {
      final result = await GetPurchase(purchaseRepository).call('purchase-1');

      expect(result, same(purchase));
      expect(purchaseRepository.calls['findById'], 'purchase-1');
    });

    test('devuelve null cuando no existe', () async {
      purchaseRepository.purchaseToReturn = null;

      final result = await GetPurchase(purchaseRepository).call('missing');

      expect(result, isNull);
    });
  });

  group('WatchPurchaseDetails', () {
    test('observa los detalles de la compra', () async {
      final result = await WatchPurchaseDetails(purchaseRepository)
          .call('purchase-1')
          .first;

      expect(result, [detail]);
      expect(purchaseRepository.calls['watchDetails'], 'purchase-1');
    });
  });

  group('GetPurchaseDetails', () {
    test('obtiene los detalles de la compra', () async {
      final result = await GetPurchaseDetails(purchaseRepository)
          .call('purchase-1');

      expect(result, [detail]);
      expect(purchaseRepository.calls['getDetails'], 'purchase-1');
    });
  });

  group('CreatePurchaseDraft', () {
    test('delega el objeto de borrador', () async {
      final result = await CreatePurchaseDraft(purchaseRepository).call(draft);

      expect(result, 'new-purchase-id');
      expect(purchaseRepository.calls['createDraft'], same(draft));
    });
  });

  group('UpdatePurchaseDraft', () {
    test('delega identificador y borrador', () async {
      await UpdatePurchaseDraft(purchaseRepository).call(
        purchaseId: 'purchase-1',
        draft: draft,
      );

      expect(purchaseRepository.calls['updateDraftHeader'], {
        'purchaseId': 'purchase-1',
        'draft': same(draft),
      });
    });
  });

  group('AddPurchaseDetail', () {
    test('delega identificador y objeto de detalle', () async {
      final result = await AddPurchaseDetail(purchaseRepository).call(
        purchaseId: 'purchase-1',
        draft: detailDraft,
      );

      expect(result, 'new-detail-id');
      expect(purchaseRepository.calls['addDetail'], {
        'purchaseId': 'purchase-1',
        'draft': same(detailDraft),
      });
    });
  });

  group('UpdatePurchaseDetail', () {
    test('delega los datos de actualización', () async {
      await UpdatePurchaseDetail(purchaseRepository).call(
        purchaseId: 'purchase-1',
        detailId: 'detail-1',
        draft: detailDraft,
      );

      expect(purchaseRepository.calls['updateDetail'], {
        'purchaseId': 'purchase-1',
        'detailId': 'detail-1',
        'draft': same(detailDraft),
      });
    });
  });

  group('RemovePurchaseDetail', () {
    test('delega los identificadores de compra y detalle', () async {
      await RemovePurchaseDetail(purchaseRepository).call(
        purchaseId: 'purchase-1',
        detailId: 'detail-1',
      );

      expect(purchaseRepository.calls['removeDetail'], {
        'purchaseId': 'purchase-1',
        'detailId': 'detail-1',
      });
    });
  });

  group('RecalculatePurchaseDraft', () {
    test('devuelve el resultado del cálculo', () async {
      final result = await RecalculatePurchaseDraft(purchaseRepository)
          .call('purchase-1');

      expect(result, same(calculation));
      expect(purchaseRepository.calls['recalculateDraft'], 'purchase-1');
    });

    test('conserva un resultado null', () async {
      purchaseRepository.calculationToReturn = null;

      final result = await RecalculatePurchaseDraft(purchaseRepository)
          .call('purchase-1');

      expect(result, isNull);
    });
  });

  group('ConfirmPurchase', () {
    test('delega la confirmación de la compra', () async {
      await ConfirmPurchase(purchaseRepository).call('purchase-1');

      expect(purchaseRepository.calls['confirmPurchase'], 'purchase-1');
    });
  });

  group('CancelPurchase', () {
    test('delega identificador y motivo', () async {
      await CancelPurchase(purchaseRepository).call(
        purchaseId: 'purchase-1',
        reason: 'Cancelación solicitada',
      );

      expect(purchaseRepository.calls['cancelPurchase'], {
        'purchaseId': 'purchase-1',
        'reason': 'Cancelación solicitada',
      });
    });
  });

  group('DeletePurchaseDraft', () {
    test('delega la eliminación del borrador', () async {
      await DeletePurchaseDraft(purchaseRepository).call('purchase-1');

      expect(purchaseRepository.calls['deleteDraft'], 'purchase-1');
    });
  });

  group('CreatePurchaseReceipt', () {
    test('delega todos los datos de la recepción', () async {
      final result = await CreatePurchaseReceipt(receiptRepository).call(
        purchaseId: 'purchase-1',
        lines: const [receiptLine],
        receivedAt: date,
        reference: 'REC-001',
        notes: 'Recepción de prueba',
      );

      expect(result, 'new-receipt-id');
      expect(receiptRepository.calls['createReceipt'], {
        'purchaseId': 'purchase-1',
        'lines': const [receiptLine],
        'receivedAt': date,
        'reference': 'REC-001',
        'notes': 'Recepción de prueba',
      });
    });

    test('conserva los parámetros opcionales null', () async {
      await CreatePurchaseReceipt(receiptRepository).call(
        purchaseId: 'purchase-1',
        lines: const [receiptLine],
      );

      expect(receiptRepository.calls['createReceipt'], {
        'purchaseId': 'purchase-1',
        'lines': const [receiptLine],
        'receivedAt': null,
        'reference': null,
        'notes': null,
      });
    });
  });

  group('WatchPurchaseReceipts', () {
    test('observa las recepciones de la compra', () async {
      final result = await WatchPurchaseReceipts(receiptRepository)
          .call('purchase-1')
          .first;

      expect(result, [receipt]);
      expect(receiptRepository.calls['watchByPurchase'], 'purchase-1');
    });
  });

  group('GetPurchaseReceipts', () {
    test('obtiene las recepciones de la compra', () async {
      final result = await GetPurchaseReceipts(receiptRepository)
          .call('purchase-1');

      expect(result, [receipt]);
      expect(receiptRepository.calls['getByPurchase'], 'purchase-1');
    });
  });

  group('GetPurchaseReceiptDetails', () {
    test('obtiene los detalles de una recepción', () async {
      final result = await GetPurchaseReceiptDetails(receiptRepository)
          .call('receipt-1');

      expect(result, [receiptDetail]);
      expect(receiptRepository.calls['getReceiptDetails'], 'receipt-1');
    });
  });

  group('GetReceivedQuantities', () {
    test('devuelve las cantidades recibidas', () async {
      final result = await GetReceivedQuantities(receiptRepository)
          .call('purchase-1');

      expect(result, {'detail-1': 1000});
      expect(receiptRepository.calls['getReceivedQuantities'], 'purchase-1');
    });
  });

  group('RegisterSupplierPayment', () {
    test('delega el objeto de pago', () async {
      final result = await RegisterSupplierPayment(paymentRepository)
          .call(paymentDraft);

      expect(result, 'new-payment-id');
      expect(paymentRepository.calls['registerPayment'], same(paymentDraft));
    });
  });

  group('WatchSupplierPayments', () {
    test('observa los pagos de la compra', () async {
      final result = await WatchSupplierPayments(paymentRepository)
          .call('purchase-1')
          .first;

      expect(result, [payment]);
      expect(paymentRepository.calls['watchByPurchase'], 'purchase-1');
    });
  });

  group('GetSupplierPayments', () {
    test('obtiene los pagos de la compra', () async {
      final result = await GetSupplierPayments(paymentRepository)
          .call('purchase-1');

      expect(result, [payment]);
      expect(paymentRepository.calls['getByPurchase'], 'purchase-1');
    });
  });

  group('GetPaidAmount', () {
    test('devuelve el importe pagado', () async {
      final result = await GetPaidAmount(paymentRepository).call('purchase-1');

      expect(result, 2500);
      expect(paymentRepository.calls['getPaidAmount'], 'purchase-1');
    });
  });

  group('GetOutstandingBalance', () {
    test('devuelve el saldo pendiente', () async {
      final result = await GetOutstandingBalance(paymentRepository)
          .call('purchase-1');

      expect(result, 7500);
      expect(paymentRepository.calls['getOutstandingBalance'], 'purchase-1');
    });
  });
}

class FakePurchaseRepository implements PurchaseRepository {
  FakePurchaseRepository({
    required this.purchase,
    required this.detail,
    required this.calculation,
  }) : purchaseToReturn = purchase,
       calculationToReturn = calculation;

  final Purchase purchase;
  final PurchaseDetail detail;
  final PurchaseCalculationResult calculation;

  Purchase? purchaseToReturn;
  PurchaseCalculationResult? calculationToReturn;

  final Map<String, Object?> calls = {};

  @override
  Stream<List<Purchase>> watchAll() {
    calls['watchAll'] = true;
    return Stream.value([purchase]);
  }

  @override
  Stream<List<Purchase>> watchByStatus(PurchaseStatus status) {
    calls['watchByStatus'] = status;
    return Stream.value([purchase]);
  }

  @override
  Future<Purchase?> findById(String purchaseId) async {
    calls['findById'] = purchaseId;
    return purchaseToReturn;
  }

  @override
  Stream<List<PurchaseDetail>> watchDetails(String purchaseId) {
    calls['watchDetails'] = purchaseId;
    return Stream.value([detail]);
  }

  @override
  Future<List<PurchaseDetail>> getDetails(String purchaseId) async {
    calls['getDetails'] = purchaseId;
    return [detail];
  }

  @override
  Future<String> createDraft(PurchaseDraft draft) async {
    calls['createDraft'] = draft;
    return 'new-purchase-id';
  }

  @override
  Future<void> updateDraftHeader({
    required String purchaseId,
    required PurchaseDraft draft,
  }) async {
    calls['updateDraftHeader'] = {
      'purchaseId': purchaseId,
      'draft': draft,
    };
  }

  @override
  Future<String> addDetail({
    required String purchaseId,
    required PurchaseDetailDraft draft,
  }) async {
    calls['addDetail'] = {
      'purchaseId': purchaseId,
      'draft': draft,
    };
    return 'new-detail-id';
  }

  @override
  Future<void> updateDetail({
    required String purchaseId,
    required String detailId,
    required PurchaseDetailDraft draft,
  }) async {
    calls['updateDetail'] = {
      'purchaseId': purchaseId,
      'detailId': detailId,
      'draft': draft,
    };
  }

  @override
  Future<void> removeDetail({
    required String purchaseId,
    required String detailId,
  }) async {
    calls['removeDetail'] = {
      'purchaseId': purchaseId,
      'detailId': detailId,
    };
  }

  @override
  Future<PurchaseCalculationResult?> recalculateDraft(
    String purchaseId,
  ) async {
    calls['recalculateDraft'] = purchaseId;
    return calculationToReturn;
  }

  @override
  Future<void> confirmPurchase(String purchaseId) async {
    calls['confirmPurchase'] = purchaseId;
  }

  @override
  Future<void> cancelPurchase({
    required String purchaseId,
    required String reason,
  }) async {
    calls['cancelPurchase'] = {
      'purchaseId': purchaseId,
      'reason': reason,
    };
  }

  @override
  Future<void> deleteDraft(String purchaseId) async {
    calls['deleteDraft'] = purchaseId;
  }
}

class FakePurchaseReceiptRepository implements PurchaseReceiptRepository {
  FakePurchaseReceiptRepository({
    required this.receipt,
    required this.detail,
  });

  final PurchaseReceipt receipt;
  final PurchaseReceiptDetail detail;

  final Map<String, Object?> calls = {};

  @override
  Future<String> createReceipt({
    required String purchaseId,
    required List<PurchaseReceiptLineInput> lines,
    DateTime? receivedAt,
    String? reference,
    String? notes,
  }) async {
    calls['createReceipt'] = {
      'purchaseId': purchaseId,
      'lines': lines,
      'receivedAt': receivedAt,
      'reference': reference,
      'notes': notes,
    };
    return 'new-receipt-id';
  }

  @override
  Stream<List<PurchaseReceipt>> watchByPurchase(String purchaseId) {
    calls['watchByPurchase'] = purchaseId;
    return Stream.value([receipt]);
  }

  @override
  Future<List<PurchaseReceipt>> getByPurchase(String purchaseId) async {
    calls['getByPurchase'] = purchaseId;
    return [receipt];
  }

  @override
  Future<List<PurchaseReceiptDetail>> getReceiptDetails(
    String receiptId,
  ) async {
    calls['getReceiptDetails'] = receiptId;
    return [detail];
  }

  @override
  Future<Map<String, int>> getReceivedQuantities(String purchaseId) async {
    calls['getReceivedQuantities'] = purchaseId;
    return {'detail-1': 1000};
  }
}

class FakeSupplierPaymentRepository implements SupplierPaymentRepository {
  FakeSupplierPaymentRepository({required this.payment});

  final SupplierPayment payment;

  final Map<String, Object?> calls = {};

  @override
  Future<String> registerPayment(SupplierPaymentDraft draft) async {
    calls['registerPayment'] = draft;
    return 'new-payment-id';
  }

  @override
  Stream<List<SupplierPayment>> watchByPurchase(String purchaseId) {
    calls['watchByPurchase'] = purchaseId;
    return Stream.value([payment]);
  }

  @override
  Future<List<SupplierPayment>> getByPurchase(String purchaseId) async {
    calls['getByPurchase'] = purchaseId;
    return [payment];
  }

  @override
  Future<int> getPaidAmount(String purchaseId) async {
    calls['getPaidAmount'] = purchaseId;
    return 2500;
  }

  @override
  Future<int> getOutstandingBalance(String purchaseId) async {
    calls['getOutstandingBalance'] = purchaseId;
    return 7500;
  }
}