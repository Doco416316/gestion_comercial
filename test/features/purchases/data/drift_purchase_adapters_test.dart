import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_comercial/core/database/app_database.dart'
    hide
        Purchase,
        PurchaseDetail,
        PurchaseReceipt,
        PurchaseReceiptDetail,
        SupplierPayment;
import 'package:gestion_comercial/features/purchases/data/drift_purchase_repository.dart';
import 'package:gestion_comercial/features/purchases/data/drift_purchase_receipt_repository.dart';
import 'package:gestion_comercial/features/purchases/data/drift_supplier_payment_repository.dart';
import 'package:gestion_comercial/features/purchases/domain/entities/purchase.dart';
import 'package:gestion_comercial/features/purchases/domain/entities/purchase_detail.dart';
import 'package:gestion_comercial/features/purchases/domain/entities/purchase_receipt.dart';
import 'package:gestion_comercial/features/purchases/domain/entities/purchase_receipt_detail.dart';
import 'package:gestion_comercial/features/purchases/domain/entities/supplier_payment.dart';
import 'package:gestion_comercial/features/purchases/domain/enums/purchase_status.dart';
import 'package:gestion_comercial/features/purchases/domain/value_objects/purchase_draft.dart';
import 'package:gestion_comercial/features/purchases/domain/value_objects/purchase_detail_draft.dart';
import 'package:gestion_comercial/features/purchases/domain/value_objects/purchase_receipt_line_input.dart';
import 'package:gestion_comercial/features/purchases/domain/value_objects/supplier_payment_draft.dart';
import 'package:gestion_comercial/features/suppliers/data/supplier_repository.dart';

void main() {
  late AppDatabase database;
  late DriftPurchaseRepository purchaseRepository;
  late DriftPurchaseReceiptRepository receiptRepository;
  late DriftSupplierPaymentRepository paymentRepository;
  late SupplierRepository supplierRepository;

  final purchaseDate = DateTime(2026, 1, 15);

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());

    purchaseRepository = DriftPurchaseRepository(database);
    receiptRepository = DriftPurchaseReceiptRepository(database);
    paymentRepository = DriftSupplierPaymentRepository(database);
    supplierRepository = SupplierRepository(database);

    await database
        .into(database.currencies)
        .insert(
          CurrenciesCompanion.insert(
            code: 'CUP',
            name: 'Peso cubano',
            symbol: 'CUP',
            isBase: const Value(true),
          ),
        );

    await database
        .into(database.products)
        .insert(
          ProductsCompanion.insert(
            id: 'product-1',
            sku: 'SKU-001',
            name: 'Producto de prueba',
            unit: const Value('unidad'),
            trackInventory: const Value(true),
          ),
        );
  });

  tearDown(() async {
    await database.close();
  });

  Future<String> createConfirmedPurchase() async {
    final supplierId = await supplierRepository.createSupplier(
      name: 'Proveedor de prueba',
    );

    final purchaseId = await purchaseRepository.createDraft(
      PurchaseDraft(
        supplierId: supplierId,
        purchaseDate: purchaseDate,
        currencyCode: 'CUP',
      ),
    );

    await purchaseRepository.addDetail(
      purchaseId: purchaseId,
      draft: const PurchaseDetailDraft(
        productId: 'product-1',
        quantityMilliUnits: 1000,
        unitCostMinorUnits: 1000,
      ),
    );

    await purchaseRepository.confirmPurchase(purchaseId);

    return purchaseId;
  }

  group('DriftPurchaseRepository', () {
    test('devuelve entidades de dominio y convierte los detalles', () async {
      final supplierId = await supplierRepository.createSupplier(
        name: 'Proveedor de prueba',
      );

      final purchaseId = await purchaseRepository.createDraft(
        PurchaseDraft(
          supplierId: supplierId,
          purchaseDate: purchaseDate,
          currencyCode: 'CUP',
        ),
      );

      final detailId = await purchaseRepository.addDetail(
        purchaseId: purchaseId,
        draft: const PurchaseDetailDraft(
          productId: 'product-1',
          quantityMilliUnits: 1000,
          unitCostMinorUnits: 1500,
        ),
      );

      final purchase = await purchaseRepository.findById(purchaseId);
      final details = await purchaseRepository.getDetails(purchaseId);

      expect(purchase, isA<Purchase>());
      expect(purchase!.id, purchaseId);
      expect(purchase.status, PurchaseStatus.draft);
      expect(purchase.currencyCode, 'CUP');

      expect(details, hasLength(1));
      expect(details.single, isA<PurchaseDetail>());
      expect(details.single.id, detailId);
      expect(details.single.productId, 'product-1');
      expect(details.single.quantityMilliUnits, 1000);
      expect(details.single.unitCostMinorUnits, 1500);
    });

    test('convierte el flujo de compras a entidades de dominio', () async {
      final purchaseId = await createConfirmedPurchase();

      final purchases = await purchaseRepository.watchAll().first;

      expect(purchases, isNotEmpty);
      expect(purchases.single, isA<Purchase>());
      expect(purchases.single.id, purchaseId);
      expect(purchases.single.status, PurchaseStatus.confirmed);
    });
  });

  group('DriftPurchaseReceiptRepository', () {
    test(
      'registra y consulta una recepciÃ³n con entidades de dominio',
      () async {
        final purchaseId = await createConfirmedPurchase();
        final details = await purchaseRepository.getDetails(purchaseId);

        final receiptId = await receiptRepository.createReceipt(
          purchaseId: purchaseId,
          lines: [
            PurchaseReceiptLineInput(
              purchaseDetailId: details.single.id,
              quantityMilliUnits: 1000,
            ),
          ],
        );

        final receipts = await receiptRepository.getByPurchase(purchaseId);
        final receiptDetails = await receiptRepository.getReceiptDetails(
          receiptId,
        );

        expect(receipts, hasLength(1));
        expect(receipts.single, isA<PurchaseReceipt>());
        expect(receipts.single.id, receiptId);
        expect(receipts.single.purchaseId, purchaseId);

        expect(receiptDetails, hasLength(1));
        expect(receiptDetails.single, isA<PurchaseReceiptDetail>());
        expect(receiptDetails.single.purchaseDetailId, details.single.id);
        expect(receiptDetails.single.quantityMilliUnits, 1000);
        expect(receiptDetails.single.inventoryMovementId, isNotNull);

        expect(await receiptRepository.getReceivedQuantities(purchaseId), {
          details.single.id: 1000,
        });
      },
    );
  });

  group('DriftSupplierPaymentRepository', () {
    test('registra y consulta pagos como entidades de dominio', () async {
      final purchaseId = await createConfirmedPurchase();

      final paymentId = await paymentRepository.registerPayment(
        SupplierPaymentDraft(
          purchaseId: purchaseId,
          amountMinorUnits: 400,
          currencyCode: 'CUP',
          paymentDate: DateTime(2026, 1, 20),
          paymentMethod: 'cash',
        ),
      );

      final payments = await paymentRepository.getByPurchase(purchaseId);

      expect(payments, hasLength(1));
      expect(payments.single, isA<SupplierPayment>());
      expect(payments.single.id, paymentId);
      expect(payments.single.purchaseId, purchaseId);
      expect(payments.single.amountMinorUnits, 400);

      expect(await paymentRepository.getPaidAmount(purchaseId), 400);
      expect(await paymentRepository.getOutstandingBalance(purchaseId), 600);
    });
  });
}
