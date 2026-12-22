import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_comercial/features/purchases/domain/purchase_calculation_service.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/balances/get_sale_outstanding_balance.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/balances/get_sale_paid_amount.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/balances/get_sale_payment_summary.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/balances/get_sale_refundable_balance.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/balances/get_sale_refunded_amount.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/details/add_sale_detail.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/details/remove_sale_detail.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/details/update_sale_detail.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/drafts/create_sale_draft.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/drafts/delete_sale_draft.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/drafts/recalculate_sale_draft.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/drafts/update_sale_draft_header.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/lifecycle/cancel_sale.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/lifecycle/confirm_sale.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/payments/register_sale_payment.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/payments/register_sale_refund.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/queries/get_sale.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/queries/get_sale_details.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/queries/get_sale_payments.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/queries/get_sale_refunds.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/queries/watch_sale_details.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/queries/watch_sale_payments.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/queries/watch_sale_refunds.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/queries/watch_sales.dart';
import 'package:gestion_comercial/features/sales/application/use_cases/queries/watch_sales_by_status.dart';
import 'package:gestion_comercial/features/sales/domain/entities/sale.dart';
import 'package:gestion_comercial/features/sales/domain/entities/sale_detail.dart';
import 'package:gestion_comercial/features/sales/domain/entities/sale_payment.dart';
import 'package:gestion_comercial/features/sales/domain/entities/sale_refund.dart';
import 'package:gestion_comercial/features/sales/domain/enums/sale_adjustment_type.dart';

import 'package:gestion_comercial/features/sales/domain/enums/sale_status.dart';
import 'package:gestion_comercial/features/sales/domain/repositories/sales_repository.dart';
import 'package:gestion_comercial/features/sales/domain/sale_payment_service.dart';

void main() {
  late FakeSalesRepository repository;

  final date = DateTime(2026, 12, 21);

  final sale = Sale(
    id: 'sale-1',
    customerId: 'customer-1',
    documentNumber: 'SALE-001',
    saleDate: date,
    currencyCode: 'USD',
    exchangeRateToBaseSnapshot: '1',
    subtotalMinorUnits: 10000,
    discountMinorUnits: 0,
    taxMinorUnits: 0,
    totalMinorUnits: 10000,
    paymentType: SalePaymentType.credit,
    status: SaleStatus.confirmed,
    confirmedAt: date,
    createdAt: date,
  );

  final detail = SaleDetail(
    id: 'detail-1',
    saleId: 'sale-1',
    productId: 'product-1',
    skuSnapshot: 'SKU-001',
    productNameSnapshot: 'Producto de prueba',
    unitSnapshot: 'unidad',
    quantityMilliUnits: 1000,
    unitPriceMinorUnits: 10000,
    discountMinorUnits: 0,
    discountType: SaleAdjustmentType.fixed,
    taxMinorUnits: 0,
    taxType: SaleAdjustmentType.fixed,
    totalMinorUnits: 10000,
  );

  final payment = SalePayment(
    id: 'payment-1',
    saleId: 'sale-1',
    amountMinorUnits: 5000,
    currencyCode: 'USD',
    exchangeRateToBaseSnapshot: '1',
    appliedAmountMinorUnits: 5000,
    paymentDate: date,
    paymentMethod: 'cash',
    createdAt: date,
  );

  final refund = SaleRefund(
    id: 'refund-1',
    saleId: 'sale-1',
    amountMinorUnits: 1000,
    currencyCode: 'USD',
    exchangeRateToBaseSnapshot: '1',
    appliedAmountMinorUnits: 1000,
    refundDate: date,
    refundMethod: 'cash',
    createdAt: date,
  );

  final calculation = PurchaseCalculationResult(
    subtotalMinorUnits: 10000,
    discountMinorUnits: 0,
    taxMinorUnits: 0,
    totalMinorUnits: 10000,
    lines: const [],
  );

  final paymentSummary = const SalePaymentSummary(
    totalMinorUnits: 10000,
    paidMinorUnits: 5000,
    balanceMinorUnits: 5000,
    status: SalePaymentStatus.partial,
  );

  setUp(() {
    repository = FakeSalesRepository(
      sale: sale,
      detail: detail,
      payment: payment,
      refund: refund,
      calculation: calculation,
      paymentSummary: paymentSummary,
    );
  });

  group('WatchSales', () {
    test('observa todas las ventas', () async {
      final result = await WatchSales(repository).call().first;

      expect(result, [sale]);
      expect(repository.calls['watchAll'], isTrue);
    });
  });

  group('WatchSalesByStatus', () {
    test('delega el estado solicitado', () async {
      final result = await WatchSalesByStatus(repository)
          .call(SaleStatus.confirmed)
          .first;

      expect(result, [sale]);
      expect(repository.calls['watchByStatus'], SaleStatus.confirmed);
    });
  });

  group('GetSale', () {
    test('busca una venta por identificador', () async {
      final result = await GetSale(repository).call('sale-1');

      expect(result, same(sale));
      expect(repository.calls['findById'], 'sale-1');
    });

    test('devuelve null cuando no existe', () async {
      repository.saleToReturn = null;

      final result = await GetSale(repository).call('missing');

      expect(result, isNull);
    });
  });

  group('WatchSaleDetails', () {
    test('observa los detalles de la venta', () async {
      final result = await WatchSaleDetails(repository)
          .call('sale-1')
          .first;

      expect(result, [detail]);
      expect(repository.calls['watchDetails'], 'sale-1');
    });
  });

  group('GetSaleDetails', () {
    test('obtiene los detalles de la venta', () async {
      final result = await GetSaleDetails(repository).call('sale-1');

      expect(result, [detail]);
      expect(repository.calls['getDetails'], 'sale-1');
    });
  });

  group('WatchSalePayments', () {
    test('observa los pagos de la venta', () async {
      final result = await WatchSalePayments(repository)
          .call('sale-1')
          .first;

      expect(result, [payment]);
      expect(repository.calls['watchPayments'], 'sale-1');
    });
  });

  group('GetSalePayments', () {
    test('obtiene los pagos de la venta', () async {
      final result = await GetSalePayments(repository).call('sale-1');

      expect(result, [payment]);
      expect(repository.calls['getPayments'], 'sale-1');
    });
  });

  group('WatchSaleRefunds', () {
    test('observa las devoluciones de la venta', () async {
      final result = await WatchSaleRefunds(repository)
          .call('sale-1')
          .first;

      expect(result, [refund]);
      expect(repository.calls['watchRefunds'], 'sale-1');
    });
  });

  group('GetSaleRefunds', () {
    test('obtiene las devoluciones de la venta', () async {
      final result = await GetSaleRefunds(repository).call('sale-1');

      expect(result, [refund]);
      expect(repository.calls['getRefunds'], 'sale-1');
    });
  });

  group('CreateSaleDraft', () {
    test('delega todos los datos del borrador', () async {
      final result = await CreateSaleDraft(repository).call(
        customerId: 'customer-1',
        saleDate: date,
        currencyCode: 'USD',
        paymentType: SalePaymentType.credit,
        documentNumber: 'SALE-001',
        notes: 'Observaciones',
      );

      expect(result, 'new-sale-id');
      expect(repository.calls['createDraft'], {
        'customerId': 'customer-1',
        'saleDate': date,
        'currencyCode': 'USD',
        'paymentType': SalePaymentType.credit,
        'documentNumber': 'SALE-001',
        'notes': 'Observaciones',
      });
    });
  });

  group('UpdateSaleDraftHeader', () {
    test('delega la actualización de la cabecera', () async {
      await UpdateSaleDraftHeader(repository).call(
        saleId: 'sale-1',
        customerId: 'customer-2',
        saleDate: date,
        currencyCode: 'EUR',
        paymentType: SalePaymentType.credit,
        documentNumber: 'SALE-002',
        notes: 'Actualización',
      );

      expect(repository.calls['updateDraftHeader'], {
        'saleId': 'sale-1',
        'customerId': 'customer-2',
        'saleDate': date,
        'currencyCode': 'EUR',
        'paymentType': SalePaymentType.credit,
        'documentNumber': 'SALE-002',
        'notes': 'Actualización',
      });
    });
  });

  group('RecalculateSaleDraft', () {
    test('devuelve el resultado del recálculo', () async {
      final result = await RecalculateSaleDraft(repository).call('sale-1');

      expect(result, same(calculation));
      expect(repository.calls['recalculateDraft'], 'sale-1');
    });

    test('conserva un resultado null', () async {
      repository.calculationToReturn = null;

      final result = await RecalculateSaleDraft(repository).call('sale-1');

      expect(result, isNull);
    });
  });

  group('DeleteSaleDraft', () {
    test('delega la eliminación del borrador', () async {
      await DeleteSaleDraft(repository).call('sale-1');

      expect(repository.calls['deleteDraft'], 'sale-1');
    });
  });

  group('AddSaleDetail', () {
    test('delega los datos de la línea y sus ajustes', () async {
      const discount = PurchaseAdjustmentInput.fixed(100);
      const tax = PurchaseAdjustmentInput.fixed(50);

      final result = await AddSaleDetail(repository).call(
        saleId: 'sale-1',
        productId: 'product-1',
        quantityMilliUnits: 2000,
        unitPriceMinorUnits: 5000,
        discount: discount,
        tax: tax,
      );

      expect(result, 'new-detail-id');
      expect(repository.calls['addDetail'], {
        'saleId': 'sale-1',
        'productId': 'product-1',
        'quantityMilliUnits': 2000,
        'unitPriceMinorUnits': 5000,
        'discount': discount,
        'tax': tax,
      });
    });
  });

  group('UpdateSaleDetail', () {
    test('delega la actualización de la línea', () async {
      const discount = PurchaseAdjustmentInput.fixed(100);
      const tax = PurchaseAdjustmentInput.fixed(50);

      await UpdateSaleDetail(repository).call(
        saleId: 'sale-1',
        detailId: 'detail-1',
        productId: 'product-2',
        quantityMilliUnits: 3000,
        unitPriceMinorUnits: 6000,
        discount: discount,
        tax: tax,
      );

      expect(repository.calls['updateDetail'], {
        'saleId': 'sale-1',
        'detailId': 'detail-1',
        'productId': 'product-2',
        'quantityMilliUnits': 3000,
        'unitPriceMinorUnits': 6000,
        'discount': discount,
        'tax': tax,
      });
    });
  });

  group('RemoveSaleDetail', () {
    test('delega la eliminación de la línea', () async {
      await RemoveSaleDetail(repository).call(
        saleId: 'sale-1',
        detailId: 'detail-1',
      );

      expect(repository.calls['removeDetail'], {
        'saleId': 'sale-1',
        'detailId': 'detail-1',
      });
    });
  });

  group('ConfirmSale', () {
    test('delega todos los datos de confirmación', () async {
      await ConfirmSale(repository).call(
        saleId: 'sale-1',
        initialPaymentMinorUnits: 2500,
        initialPaymentMethod: 'transfer',
        paymentDate: date,
        paymentReference: 'REF-001',
        paymentNotes: 'Pago inicial',
      );

      expect(repository.calls['confirmSale'], {
        'saleId': 'sale-1',
        'initialPaymentMinorUnits': 2500,
        'initialPaymentMethod': 'transfer',
        'paymentDate': date,
        'paymentReference': 'REF-001',
        'paymentNotes': 'Pago inicial',
      });
    });

    test('conserva los valores predeterminados', () async {
      await ConfirmSale(repository).call(saleId: 'sale-1');

      expect(repository.calls['confirmSale'], {
        'saleId': 'sale-1',
        'initialPaymentMinorUnits': 0,
        'initialPaymentMethod': 'cash',
        'paymentDate': null,
        'paymentReference': null,
        'paymentNotes': null,
      });
    });
  });

  group('CancelSale', () {
    test('delega el identificador y el motivo', () async {
      await CancelSale(repository).call(
        saleId: 'sale-1',
        reason: 'Cancelación solicitada',
      );

      expect(repository.calls['cancelSale'], {
        'saleId': 'sale-1',
        'reason': 'Cancelación solicitada',
      });
    });
  });

  group('RegisterSalePayment', () {
    test('delega todos los datos del pago', () async {
      final result = await RegisterSalePayment(repository).call(
        saleId: 'sale-1',
        amountMinorUnits: 2500,
        currencyCode: 'USD',
        paymentDate: date,
        paymentMethod: 'cash',
        reference: 'PAY-001',
        notes: 'Abono',
      );

      expect(result, 'new-payment-id');
      expect(repository.calls['registerPayment'], {
        'saleId': 'sale-1',
        'amountMinorUnits': 2500,
        'currencyCode': 'USD',
        'paymentDate': date,
        'paymentMethod': 'cash',
        'reference': 'PAY-001',
        'notes': 'Abono',
      });
    });
  });

  group('RegisterSaleRefund', () {
    test('delega todos los datos de la devolución', () async {
      final result = await RegisterSaleRefund(repository).call(
        saleId: 'sale-1',
        amountMinorUnits: 1000,
        currencyCode: 'USD',
        refundDate: date,
        refundMethod: 'cash',
        reference: 'REF-001',
        notes: 'Devolución parcial',
      );

      expect(result, 'new-refund-id');
      expect(repository.calls['registerRefund'], {
        'saleId': 'sale-1',
        'amountMinorUnits': 1000,
        'currencyCode': 'USD',
        'refundDate': date,
        'refundMethod': 'cash',
        'reference': 'REF-001',
        'notes': 'Devolución parcial',
      });
    });
  });

  group('GetSalePaidAmount', () {
    test('devuelve el importe pagado', () async {
      final result = await GetSalePaidAmount(repository).call('sale-1');

      expect(result, 5000);
      expect(repository.calls['getPaidAmount'], 'sale-1');
    });
  });

  group('GetSaleOutstandingBalance', () {
    test('devuelve el saldo pendiente', () async {
      final result = await GetSaleOutstandingBalance(repository)
          .call('sale-1');

      expect(result, 5000);
      expect(repository.calls['getOutstandingBalance'], 'sale-1');
    });
  });

  group('GetSaleRefundedAmount', () {
    test('devuelve el importe reembolsado', () async {
      final result = await GetSaleRefundedAmount(repository).call('sale-1');

      expect(result, 1000);
      expect(repository.calls['getRefundedAmount'], 'sale-1');
    });
  });

  group('GetSaleRefundableBalance', () {
    test('devuelve el saldo reembolsable', () async {
      final result = await GetSaleRefundableBalance(repository)
          .call('sale-1');

      expect(result, 4000);
      expect(repository.calls['getRefundableBalance'], 'sale-1');
    });
  });

  group('GetSalePaymentSummary', () {
    test('devuelve el resumen de pagos', () async {
      final result = await GetSalePaymentSummary(repository).call('sale-1');

      expect(result, same(paymentSummary));
      expect(repository.calls['getPaymentSummary'], 'sale-1');
    });
  });
}

class FakeSalesRepository implements SalesRepository {
  FakeSalesRepository({
    required this.sale,
    required this.detail,
    required this.payment,
    required this.refund,
    required this.calculation,
    required this.paymentSummary,
  }) : saleToReturn = sale,
       calculationToReturn = calculation;

  final Sale sale;
  final SaleDetail detail;
  final SalePayment payment;
  final SaleRefund refund;
  final PurchaseCalculationResult calculation;
  final SalePaymentSummary paymentSummary;

  Sale? saleToReturn;
  PurchaseCalculationResult? calculationToReturn;

  final Map<String, Object?> calls = {};

  @override
  Stream<List<Sale>> watchAll() {
    calls['watchAll'] = true;
    return Stream.value([sale]);
  }

  @override
  Stream<List<Sale>> watchByStatus(SaleStatus status) {
    calls['watchByStatus'] = status;
    return Stream.value([sale]);
  }

  @override
  Future<Sale?> findById(String id) async {
    calls['findById'] = id;
    return saleToReturn;
  }

  @override
  Stream<List<SaleDetail>> watchDetails(String saleId) {
    calls['watchDetails'] = saleId;
    return Stream.value([detail]);
  }

  @override
  Future<List<SaleDetail>> getDetails(String saleId) async {
    calls['getDetails'] = saleId;
    return [detail];
  }

  @override
  Stream<List<SalePayment>> watchPayments(String saleId) {
    calls['watchPayments'] = saleId;
    return Stream.value([payment]);
  }

  @override
  Future<List<SalePayment>> getPayments(String saleId) async {
    calls['getPayments'] = saleId;
    return [payment];
  }

  @override
  Stream<List<SaleRefund>> watchRefunds(String saleId) {
    calls['watchRefunds'] = saleId;
    return Stream.value([refund]);
  }

  @override
  Future<List<SaleRefund>> getRefunds(String saleId) async {
    calls['getRefunds'] = saleId;
    return [refund];
  }

  @override
  Future<String> createDraft({
    String? customerId,
    required DateTime saleDate,
    required String currencyCode,
    required SalePaymentType paymentType,
    String? documentNumber,
    String? notes,
  }) async {
    calls['createDraft'] = {
      'customerId': customerId,
      'saleDate': saleDate,
      'currencyCode': currencyCode,
      'paymentType': paymentType,
      'documentNumber': documentNumber,
      'notes': notes,
    };
    return 'new-sale-id';
  }

  @override
  Future<void> updateDraftHeader({
    required String saleId,
    String? customerId,
    required DateTime saleDate,
    required String currencyCode,
    required SalePaymentType paymentType,
    String? documentNumber,
    String? notes,
  }) async {
    calls['updateDraftHeader'] = {
      'saleId': saleId,
      'customerId': customerId,
      'saleDate': saleDate,
      'currencyCode': currencyCode,
      'paymentType': paymentType,
      'documentNumber': documentNumber,
      'notes': notes,
    };
  }

  @override
  Future<String> addDetail({
    required String saleId,
    required String productId,
    required int quantityMilliUnits,
    required int unitPriceMinorUnits,
    PurchaseAdjustmentInput discount =
        const PurchaseAdjustmentInput.fixed(0),
    PurchaseAdjustmentInput tax =
        const PurchaseAdjustmentInput.fixed(0),
  }) async {
    calls['addDetail'] = {
      'saleId': saleId,
      'productId': productId,
      'quantityMilliUnits': quantityMilliUnits,
      'unitPriceMinorUnits': unitPriceMinorUnits,
      'discount': discount,
      'tax': tax,
    };
    return 'new-detail-id';
  }

  @override
  Future<void> updateDetail({
    required String saleId,
    required String detailId,
    required String productId,
    required int quantityMilliUnits,
    required int unitPriceMinorUnits,
    PurchaseAdjustmentInput discount =
        const PurchaseAdjustmentInput.fixed(0),
    PurchaseAdjustmentInput tax =
        const PurchaseAdjustmentInput.fixed(0),
  }) async {
    calls['updateDetail'] = {
      'saleId': saleId,
      'detailId': detailId,
      'productId': productId,
      'quantityMilliUnits': quantityMilliUnits,
      'unitPriceMinorUnits': unitPriceMinorUnits,
      'discount': discount,
      'tax': tax,
    };
  }

  @override
  Future<void> removeDetail({
    required String saleId,
    required String detailId,
  }) async {
    calls['removeDetail'] = {
      'saleId': saleId,
      'detailId': detailId,
    };
  }

  @override
  Future<void> deleteDraft(String saleId) async {
    calls['deleteDraft'] = saleId;
  }

  @override
  Future<PurchaseCalculationResult?> recalculateDraft(String saleId) async {
    calls['recalculateDraft'] = saleId;
    return calculationToReturn;
  }

  @override
  Future<void> confirmSale({
    required String saleId,
    int initialPaymentMinorUnits = 0,
    String initialPaymentMethod = 'cash',
    DateTime? paymentDate,
    String? paymentReference,
    String? paymentNotes,
  }) async {
    calls['confirmSale'] = {
      'saleId': saleId,
      'initialPaymentMinorUnits': initialPaymentMinorUnits,
      'initialPaymentMethod': initialPaymentMethod,
      'paymentDate': paymentDate,
      'paymentReference': paymentReference,
      'paymentNotes': paymentNotes,
    };
  }

  @override
  Future<void> cancelSale({
    required String saleId,
    required String reason,
  }) async {
    calls['cancelSale'] = {
      'saleId': saleId,
      'reason': reason,
    };
  }

  @override
  Future<String> registerPayment({
    required String saleId,
    required int amountMinorUnits,
    required String currencyCode,
    required DateTime paymentDate,
    required String paymentMethod,
    String? reference,
    String? notes,
  }) async {
    calls['registerPayment'] = {
      'saleId': saleId,
      'amountMinorUnits': amountMinorUnits,
      'currencyCode': currencyCode,
      'paymentDate': paymentDate,
      'paymentMethod': paymentMethod,
      'reference': reference,
      'notes': notes,
    };
    return 'new-payment-id';
  }

  @override
  Future<String> registerRefund({
    required String saleId,
    required int amountMinorUnits,
    required String currencyCode,
    required DateTime refundDate,
    required String refundMethod,
    String? reference,
    String? notes,
  }) async {
    calls['registerRefund'] = {
      'saleId': saleId,
      'amountMinorUnits': amountMinorUnits,
      'currencyCode': currencyCode,
      'refundDate': refundDate,
      'refundMethod': refundMethod,
      'reference': reference,
      'notes': notes,
    };
    return 'new-refund-id';
  }

  @override
  Future<int> getRefundedAmount(String saleId) async {
    calls['getRefundedAmount'] = saleId;
    return 1000;
  }

  @override
  Future<int> getRefundableBalance(String saleId) async {
    calls['getRefundableBalance'] = saleId;
    return 4000;
  }

  @override
  Future<int> getPaidAmount(String saleId) async {
    calls['getPaidAmount'] = saleId;
    return 5000;
  }

  @override
  Future<int> getOutstandingBalance(String saleId) async {
    calls['getOutstandingBalance'] = saleId;
    return 5000;
  }

  @override
  Future<SalePaymentSummary> getPaymentSummary(String saleId) async {
    calls['getPaymentSummary'] = saleId;
    return paymentSummary;
  }
}