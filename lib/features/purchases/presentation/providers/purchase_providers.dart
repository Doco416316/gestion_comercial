import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/database_provider.dart';

// Catálogos de otros módulos, expuestos mediante sus entidades de dominio.
import '../../../suppliers/presentation/providers/supplier_providers.dart'
    show domainSuppliersStreamProvider;
import '../../../products/presentation/providers/product_providers.dart'
    show domainProductsStreamProvider;
import '../../../settings/presentation/providers/settings_providers.dart'
    show settingsCurrenciesProvider;

// Application: consultas.
import '../../application/use_cases/queries/watch_purchases.dart';
import '../../application/use_cases/queries/get_purchase.dart';
import '../../application/use_cases/queries/watch_purchase_details.dart';
import '../../application/use_cases/receipts/watch_purchase_receipts.dart';
import '../../application/use_cases/receipts/get_received_quantities.dart';
import '../../application/use_cases/payments/watch_supplier_payments.dart';

// Application: operaciones.
import '../../application/use_cases/drafts/create_purchase_draft.dart';
import '../../application/use_cases/details/add_purchase_detail.dart';
import '../../application/use_cases/details/update_purchase_detail.dart';
import '../../application/use_cases/details/remove_purchase_detail.dart';
import '../../application/use_cases/lifecycle/confirm_purchase.dart';
import '../../application/use_cases/receipts/create_purchase_receipt.dart';
import '../../application/use_cases/payments/register_supplier_payment.dart';

// Data.
import '../../data/drift_purchase_repository.dart';
import '../../data/drift_purchase_receipt_repository.dart';
import '../../data/drift_supplier_payment_repository.dart';

// Domain.
import '../../domain/repositories/purchase_repository.dart' as domain_purchases;
import '../../domain/repositories/purchase_receipt_repository.dart'
    as domain_receipts;
import '../../domain/repositories/supplier_payment_repository.dart'
    as domain_payments;

// -----------------------------------------------------------------------------
// Repositorios de Dominio.
// -----------------------------------------------------------------------------

final domainPurchaseRepositoryProvider =
    Provider<domain_purchases.PurchaseRepository>((ref) {
      return DriftPurchaseRepository(ref.watch(appDatabaseProvider));
    });

final domainPurchaseReceiptRepositoryProvider =
    Provider<domain_receipts.PurchaseReceiptRepository>((ref) {
      return DriftPurchaseReceiptRepository(ref.watch(appDatabaseProvider));
    });

final domainSupplierPaymentRepositoryProvider =
    Provider<domain_payments.SupplierPaymentRepository>((ref) {
      return DriftSupplierPaymentRepository(ref.watch(appDatabaseProvider));
    });

// -----------------------------------------------------------------------------
// Casos de uso: consultas.
// -----------------------------------------------------------------------------

final watchPurchasesUseCaseProvider = Provider<WatchPurchases>((ref) {
  return WatchPurchases(ref.watch(domainPurchaseRepositoryProvider));
});

final getPurchaseUseCaseProvider = Provider<GetPurchase>((ref) {
  return GetPurchase(ref.watch(domainPurchaseRepositoryProvider));
});

final watchPurchaseDetailsUseCaseProvider = Provider<WatchPurchaseDetails>((
  ref,
) {
  return WatchPurchaseDetails(ref.watch(domainPurchaseRepositoryProvider));
});

final watchPurchaseReceiptsUseCaseProvider = Provider<WatchPurchaseReceipts>((
  ref,
) {
  return WatchPurchaseReceipts(
    ref.watch(domainPurchaseReceiptRepositoryProvider),
  );
});

final getReceivedQuantitiesUseCaseProvider = Provider<GetReceivedQuantities>((
  ref,
) {
  return GetReceivedQuantities(
    ref.watch(domainPurchaseReceiptRepositoryProvider),
  );
});

final watchSupplierPaymentsUseCaseProvider = Provider<WatchSupplierPayments>((
  ref,
) {
  return WatchSupplierPayments(
    ref.watch(domainSupplierPaymentRepositoryProvider),
  );
});

// -----------------------------------------------------------------------------
// Casos de uso: operaciones.
// -----------------------------------------------------------------------------

final createPurchaseDraftUseCaseProvider = Provider<CreatePurchaseDraft>((ref) {
  return CreatePurchaseDraft(ref.watch(domainPurchaseRepositoryProvider));
});

final addPurchaseDetailUseCaseProvider = Provider<AddPurchaseDetail>((ref) {
  return AddPurchaseDetail(ref.watch(domainPurchaseRepositoryProvider));
});

final updatePurchaseDetailUseCaseProvider = Provider<UpdatePurchaseDetail>((
  ref,
) {
  return UpdatePurchaseDetail(ref.watch(domainPurchaseRepositoryProvider));
});

final removePurchaseDetailUseCaseProvider = Provider<RemovePurchaseDetail>((
  ref,
) {
  return RemovePurchaseDetail(ref.watch(domainPurchaseRepositoryProvider));
});

final confirmPurchaseUseCaseProvider = Provider<ConfirmPurchase>((ref) {
  return ConfirmPurchase(ref.watch(domainPurchaseRepositoryProvider));
});

final createPurchaseReceiptUseCaseProvider = Provider<CreatePurchaseReceipt>((
  ref,
) {
  return CreatePurchaseReceipt(
    ref.watch(domainPurchaseReceiptRepositoryProvider),
  );
});

final registerSupplierPaymentUseCaseProvider =
    Provider<RegisterSupplierPayment>((ref) {
      return RegisterSupplierPayment(
        ref.watch(domainSupplierPaymentRepositoryProvider),
      );
    });

// -----------------------------------------------------------------------------
// Providers de lectura basados en Dominio y Aplicación.
// Se mantienen separados de los heredados hasta migrar las pantallas.
// -----------------------------------------------------------------------------

final domainPurchasesStreamProvider = StreamProvider((ref) {
  return ref.watch(watchPurchasesUseCaseProvider).call();
});

final domainPurchaseByIdProvider = FutureProvider.family((ref, String id) {
  return ref.watch(getPurchaseUseCaseProvider).call(id);
});

final domainPurchaseDetailsProvider = StreamProvider.family((ref, String id) {
  return ref.watch(watchPurchaseDetailsUseCaseProvider).call(id);
});

final domainPurchaseReceiptsProvider = StreamProvider.family((ref, String id) {
  return ref.watch(watchPurchaseReceiptsUseCaseProvider).call(id);
});

final domainPurchaseReceivedQuantitiesProvider = FutureProvider.family((
  ref,
  String id,
) {
  ref.watch(domainPurchaseReceiptsProvider(id));
  return ref.watch(getReceivedQuantitiesUseCaseProvider).call(id);
});

final domainPurchasePaymentsProvider = StreamProvider.family((ref, String id) {
  return ref.watch(watchSupplierPaymentsUseCaseProvider).call(id);
});

// -----------------------------------------------------------------------------
// Catálogos: entidades de dominio de sus respectivos módulos.
// Se conserva el comportamiento anterior: todos los proveedores, solo
// productos activos y todas las monedas.
// -----------------------------------------------------------------------------

final purchaseSuppliersProvider = domainSuppliersStreamProvider(true);

final purchaseProductsProvider = domainProductsStreamProvider(false);

final purchaseCurrenciesProvider = settingsCurrenciesProvider;
