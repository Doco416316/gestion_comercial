import 'package:decimal/decimal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'sale_form_page.dart';
import '../domain/entities/sale.dart' as sale_domain;
import '../domain/entities/sale_detail.dart' as sale_detail_domain;
import '../domain/entities/sale_payment.dart' as sale_payment_domain;
import '../domain/entities/sale_refund.dart' as sale_refund_domain;
import '../domain/entities/currency.dart' as currency_domain;
import '../domain/enums/sale_status.dart';
import '../domain/enums/sale_payment_type.dart';
import '../application/use_cases/details/remove_sale_detail.dart';
import '../application/use_cases/lifecycle/confirm_sale.dart';
import '../application/use_cases/lifecycle/cancel_sale.dart';
import '../application/use_cases/drafts/delete_sale_draft.dart';
import '../application/use_cases/payments/register_sale_payment.dart';
import '../application/use_cases/payments/register_sale_refund.dart';
import 'providers/sales_providers.dart';

class SaleDetailPage extends ConsumerWidget {
  const SaleDetailPage({required this.saleId, super.key});

  final String saleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saleAsync = ref.watch(saleByIdProvider(saleId));
    final detailsAsync = ref.watch(saleDetailsProvider(saleId));
    final paymentsAsync = ref.watch(salePaymentsProvider(saleId));
    final refundsAsync = ref.watch(saleRefundsProvider(saleId));
    final customersAsync = ref.watch(salesCustomersProvider);
    final currenciesAsync = ref.watch(salesCurrenciesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de venta'),
        actions: [
          IconButton(
            tooltip: 'Volver a ventas',
            onPressed: () => context.go('/sales'),
            icon: const Icon(Icons.list_alt),
          ),
        ],
      ),
      body: saleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _message('No se pudo cargar la venta: $error'),
        data: (sale) {
          if (sale == null) {
            return _message('La venta ya no existe.');
          }

          return currenciesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) =>
                _message('No se pudieron cargar las monedas: $error'),
            data: (currencies) {
              final matchingCurrency = currencies.where(
                (item) => item.code == sale.currencyCode,
              );
              final selectedCurrency = matchingCurrency.isEmpty
                  ? null
                  : matchingCurrency.first;

              return customersAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) =>
                    _message('No se pudieron cargar los clientes: $error'),
                data: (customers) {
                  final customer = customers.where(
                    (item) => item.id == sale.customerId,
                  );
                  final customerName = customer.isEmpty
                      ? (sale.customerId == null
                            ? 'Sin cliente'
                            : 'Cliente no disponible')
                      : customer.first.name;

                  return detailsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, _) =>
                        _message('No se pudieron cargar los productos: $error'),
                    data: (details) => paymentsAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (error, _) =>
                          _message('No se pudieron cargar los pagos: $error'),
                      data: (payments) => refundsAsync.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (error, _) => _message(
                          'No se pudieron cargar las devoluciones: $error',
                        ),
                        data: (refunds) => _buildContent(
                          context,
                          ref,
                          sale,
                          details,
                          payments,
                          refunds,
                          currencies,
                          selectedCurrency,
                          customerName,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    sale_domain.Sale sale,
    List<sale_detail_domain.SaleDetail> details,
    List<sale_payment_domain.SalePayment> payments,
    List<sale_refund_domain.SaleRefund> refunds,
    List<currency_domain.Currency> currencies,
    currency_domain.Currency? currency,
    String customerName,
  ) {
    final paid = payments.fold<int>(
      0,
      (total, payment) => total + payment.appliedAmountMinorUnits,
    );

    final refunded = refunds.fold<int>(
      0,
      (total, refund) => total + refund.appliedAmountMinorUnits,
    );

    final refundable = paid - refunded;

    // Una venta cancelada ya no tiene deuda cobrable.
    final balance = sale.status == SaleStatus.cancelled
        ? 0
        : sale.totalMinorUnits - paid;

    final isDraft = sale.status == SaleStatus.draft;
    final isConfirmed = sale.status == SaleStatus.confirmed;
    final isCancelled = sale.status == SaleStatus.cancelled;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            sale.documentNumber?.isNotEmpty == true
                                ? 'Venta ${sale.documentNumber}'
                                : 'Venta ${sale.id.substring(0, 8)}',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        _StatusChip(status: sale.status),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(label: 'Cliente', value: customerName),
                    _InfoRow(label: 'Fecha', value: _date(sale.saleDate)),
                    _InfoRow(
                      label: 'Condición',
                      value: sale.paymentType == SalePaymentType.cash
                          ? 'Contado'
                          : 'Crédito',
                    ),
                    _InfoRow(label: 'Moneda', value: sale.currencyCode),
                    if (sale.notes?.isNotEmpty == true)
                      _InfoRow(label: 'Notas', value: sale.notes!),
                    if (isCancelled &&
                        sale.cancellationReason?.isNotEmpty == true)
                      _InfoRow(
                        label: 'Motivo',
                        value: sale.cancellationReason!,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Productos',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (isDraft)
                  FilledButton.tonalIcon(
                    onPressed: () => showAddSaleLineDialog(
                      context: context,
                      ref: ref,
                      sale: sale,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (details.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Esta venta todavía no tiene productos.'),
                ),
              )
            else
              ...details.map(
                (detail) => Card(
                  child: ListTile(
                    title: Text(detail.productNameSnapshot),
                    subtitle: Text(
                      '${detail.skuSnapshot} · '
                      '${_quantity(detail.quantityMilliUnits)} '
                      '${detail.unitSnapshot} × '
                      '${_money(detail.unitPriceMinorUnits, sale.currencyCode, currency)}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _money(
                            detail.totalMinorUnits,
                            sale.currencyCode,
                            currency,
                          ),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (isDraft)
                          IconButton(
                            tooltip: 'Quitar producto',
                            onPressed: () =>
                                _removeDetail(context, ref, sale, detail),
                            icon: const Icon(Icons.delete_outline),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    _AmountRow(
                      label: 'Subtotal',
                      value: _money(
                        sale.subtotalMinorUnits,
                        sale.currencyCode,
                        currency,
                      ),
                    ),
                    _AmountRow(
                      label: 'Descuentos',
                      value: _money(
                        sale.discountMinorUnits,
                        sale.currencyCode,
                        currency,
                      ),
                    ),
                    _AmountRow(
                      label: 'Impuestos',
                      value: _money(
                        sale.taxMinorUnits,
                        sale.currencyCode,
                        currency,
                      ),
                    ),
                    const Divider(height: 24),
                    _AmountRow(
                      label: 'Total original',
                      value: _money(
                        sale.totalMinorUnits,
                        sale.currencyCode,
                        currency,
                      ),
                      emphasized: true,
                    ),
                    if (isConfirmed) ...[
                      const Divider(height: 24),
                      _AmountRow(
                        label: 'Importe cobrado',
                        value: _money(paid, sale.currencyCode, currency),
                      ),
                      _AmountRow(
                        label: 'Saldo pendiente',
                        value: _money(balance, sale.currencyCode, currency),
                        emphasized: true,
                      ),
                    ],
                    if (isCancelled) ...[
                      const Divider(height: 24),
                      _AmountRow(
                        label: 'Importe recibido',
                        value: _money(paid, sale.currencyCode, currency),
                      ),
                      _AmountRow(
                        label: 'Importe devuelto',
                        value: _money(refunded, sale.currencyCode, currency),
                      ),
                      const Divider(height: 12),
                      _AmountRow(
                        label: 'Pendiente de devolución',
                        value: _money(refundable, sale.currencyCode, currency),
                        emphasized: true,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Historial de pagos.
            if (payments.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                'Pagos registrados',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              ...payments.map(
                (payment) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.payments_outlined),
                    title: Text(
                      _money(
                        payment.appliedAmountMinorUnits,
                        sale.currencyCode,
                        currency,
                      ),
                    ),
                    subtitle: Text(
                      '${_date(payment.paymentDate)} · '
                      '${payment.paymentMethod}',
                    ),
                    trailing: Text(
                      '${_formatMajor(payment.amountMinorUnits, _digitsFor(payment.currencyCode, currencies))} ${payment.currencyCode}',
                      textAlign: TextAlign.end,
                    ),
                  ),
                ),
              ),
            ],

            // Historial de devoluciones.
            if (refunds.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                'Devoluciones registradas',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              ...refunds.map(
                (refund) => Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.currency_exchange,
                      color: Colors.orange,
                    ),
                    title: Text(
                      _money(
                        refund.appliedAmountMinorUnits,
                        sale.currencyCode,
                        currency,
                      ),
                    ),
                    subtitle: Text(
                      '${_date(refund.refundDate)} · '
                      '${refund.refundMethod}'
                      '${refund.reference?.isNotEmpty == true ? ' · ${refund.reference}' : ''}',
                    ),
                    trailing: Text(
                      '${_formatMajor(refund.amountMinorUnits, _digitsFor(refund.currencyCode, currencies))} ${refund.currencyCode}',
                      textAlign: TextAlign.end,
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Acciones de borradores.
            if (isDraft) ...[
              FilledButton.icon(
                onPressed: details.isEmpty
                    ? null
                    : () => _confirm(context, ref, sale, currency),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Confirmar venta'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _deleteDraft(context, ref, sale),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Eliminar borrador'),
              ),
            ],

            // Acciones de ventas confirmadas.
            if (isConfirmed) ...[
              if (balance > 0) ...[
                FilledButton.icon(
                  onPressed: () =>
                      _registerPayment(context, ref, sale, currency),
                  icon: const Icon(Icons.payments_outlined),
                  label: const Text('Registrar abono'),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton.icon(
                onPressed: () => _cancelSale(context, ref, sale),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Cancelar venta'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
              ),
            ],

            // Las devoluciones solo se registran en ventas canceladas.
            if (isCancelled && refundable > 0) ...[
              FilledButton.icon(
                onPressed: currencies.isEmpty
                    ? null
                    : () => _registerRefund(context, ref, sale, currencies),
                icon: const Icon(Icons.currency_exchange),
                label: const Text('Registrar devolución'),
              ),
              if (currencies.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'No hay monedas activas disponibles para registrar '
                    'la devolución.',
                  ),
                ),
            ],

            if (isCancelled && refundable == 0 && paid > 0)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.check_circle_outline),
                  title: Text('Devolución completada'),
                  subtitle: Text('Todo el importe recibido ya fue devuelto.'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _message(String value) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(value, textAlign: TextAlign.center),
    ),
  );

  Future<void> _removeDetail(
    BuildContext context,
    WidgetRef ref,
    sale_domain.Sale sale,
    sale_detail_domain.SaleDetail detail,
  ) async {
    try {
      await RemoveSaleDetail(ref.read(salesRepositoryProvider))
          .call(saleId: sale.id, detailId: detail.id);
    } catch (error) {
      if (context.mounted) {
        _snack(context, 'No se pudo quitar el producto: $error');
      }
    }
  }

  Future<void> _confirm(
    BuildContext context,
    WidgetRef ref,
    sale_domain.Sale sale,
    currency_domain.Currency? currency,
  ) async {
    final payment = await showDialog<_PaymentEntry>(
      context: context,
      builder: (_) => _PaymentEntryDialog(
        title: 'Confirmar venta',
        description: sale.paymentType == SalePaymentType.cash
            ? 'La venta de contado debe quedar pagada en su totalidad.'
            : 'Indica el abono inicial. Puedes registrar el resto después.',
        initialAmountMinor: sale.paymentType == SalePaymentType.cash
            ? sale.totalMinorUnits
            : 0,
        digits: currency?.decimalDigits ?? 2,
        readOnlyAmount: sale.paymentType == SalePaymentType.cash,
        actionLabel: 'Confirmar',
      ),
    );

    if (payment == null || !context.mounted) {
      return;
    }

    try {
      await ConfirmSale(ref.read(salesRepositoryProvider)).call(
        saleId: sale.id,
        initialPaymentMinorUnits: payment.amountMinorUnits,
        initialPaymentMethod: payment.method,
      );

      if (context.mounted) {
        _snack(context, 'Venta confirmada correctamente.');
      }
    } catch (error) {
      if (context.mounted) {
        _snack(context, 'No se pudo confirmar la venta: $error');
      }
    }
  }

  Future<void> _registerPayment(
    BuildContext context,
    WidgetRef ref,
    sale_domain.Sale sale,
    currency_domain.Currency? currency,
  ) async {
    final payment = await showDialog<_PaymentEntry>(
      context: context,
      builder: (_) => _PaymentEntryDialog(
        title: 'Registrar abono',
        description: 'El importe se registrará en ${sale.currencyCode}.',
        initialAmountMinor: 0,
        digits: currency?.decimalDigits ?? 2,
        actionLabel: 'Registrar abono',
      ),
    );

    if (payment == null || !context.mounted) {
      return;
    }

    try {
      await RegisterSalePayment(ref.read(salesRepositoryProvider)).call(
        saleId: sale.id,
        amountMinorUnits: payment.amountMinorUnits,
        currencyCode: sale.currencyCode,
        paymentDate: DateTime.now(),
        paymentMethod: payment.method,
      );

      if (context.mounted) {
        _snack(context, 'Abono registrado correctamente.');
      }
    } catch (error) {
      if (context.mounted) {
        _snack(context, 'No se pudo registrar el abono: $error');
      }
    }
  }

  Future<void> _registerRefund(
    BuildContext context,
    WidgetRef ref,
    sale_domain.Sale sale,
    List<currency_domain.Currency> currencies,
  ) async {
    if (currencies.isEmpty) {
      _snack(context, 'No hay monedas activas disponibles.');
      return;
    }

    final matchingCurrency = currencies.where(
      (item) => item.code == sale.currencyCode,
    );

    final initialCurrencyCode = matchingCurrency.isNotEmpty
        ? matchingCurrency.first.code
        : currencies.first.code;

    final refund = await showDialog<_RefundEntry>(
      context: context,
      builder: (_) => _RefundEntryDialog(
        currencies: currencies,
        initialCurrencyCode: initialCurrencyCode,
      ),
    );

    if (refund == null || !context.mounted) {
      return;
    }

    try {
      await RegisterSaleRefund(ref.read(salesRepositoryProvider)).call(
        saleId: sale.id,
        amountMinorUnits: refund.amountMinorUnits,
        currencyCode: refund.currencyCode,
        refundDate: DateTime.now(),
        refundMethod: refund.method,
        reference: refund.reference,
        notes: refund.notes,
      );

      if (context.mounted) {
        _snack(context, 'Devolución registrada correctamente.');
      }
    } catch (error) {
      if (context.mounted) {
        _snack(context, 'No se pudo registrar la devolución: $error');
      }
    }
  }

  Future<void> _cancelSale(
    BuildContext context,
    WidgetRef ref,
    sale_domain.Sale sale,
  ) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        String cancellationReason = '';

        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Cancelar venta'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Se repondrá el inventario mediante movimientos '
                  'compensatorios. Los pagos históricos se conservarán '
                  'sin modificaciones; las devoluciones de dinero '
                  'deberán registrarse por separado.',
                ),
                const SizedBox(height: 16),
                TextField(
                  autofocus: true,
                  maxLength: 250,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Motivo de cancelación',
                    hintText: 'Describe por qué se cancela la venta',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  onChanged: (value) {
                    setState(() => cancellationReason = value);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Volver'),
              ),
              FilledButton(
                onPressed: cancellationReason.trim().isEmpty
                    ? null
                    : () => Navigator.pop(
                        dialogContext,
                        cancellationReason.trim(),
                      ),
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Theme.of(context).colorScheme.onError,
                ),
                child: const Text('Confirmar cancelación'),
              ),
            ],
          ),
        );
      },
    );

    if (reason == null || !context.mounted) {
      return;
    }

    try {
      await CancelSale(ref.read(salesRepositoryProvider))
          .call(saleId: sale.id, reason: reason);

      if (context.mounted) {
        _snack(context, 'Venta cancelada correctamente.');
      }
    } catch (error) {
      if (context.mounted) {
        _snack(context, 'No se pudo cancelar la venta: $error');
      }
    }
  }

  Future<void> _deleteDraft(
    BuildContext context,
    WidgetRef ref,
    sale_domain.Sale sale,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar borrador'),
        content: const Text(
          'Esta operación eliminará la venta y sus detalles. ¿Continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      await DeleteSaleDraft(ref.read(salesRepositoryProvider)).call(sale.id);
      if (context.mounted) {
        context.go('/sales');
      }
    } catch (error) {
      if (context.mounted) {
        _snack(context, 'No se pudo eliminar: $error');
      }
    }
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _PaymentEntry {
  const _PaymentEntry({required this.amountMinorUnits, required this.method});

  final int amountMinorUnits;
  final String method;
}

class _RefundEntry {
  const _RefundEntry({
    required this.amountMinorUnits,
    required this.currencyCode,
    required this.method,
    this.reference,
    this.notes,
  });

  final int amountMinorUnits;
  final String currencyCode;
  final String method;
  final String? reference;
  final String? notes;
}

class _PaymentEntryDialog extends StatefulWidget {
  const _PaymentEntryDialog({
    required this.title,
    required this.description,
    required this.initialAmountMinor,
    required this.digits,
    required this.actionLabel,
    this.readOnlyAmount = false,
  });

  final String title;
  final String description;
  final int initialAmountMinor;
  final int digits;
  final String actionLabel;
  final bool readOnlyAmount;

  @override
  State<_PaymentEntryDialog> createState() => _PaymentEntryDialogState();
}

class _PaymentEntryDialogState extends State<_PaymentEntryDialog> {
  late final TextEditingController _amountController;
  final _methodController = TextEditingController(text: 'cash');

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: _formatMajor(widget.initialAmountMinor, widget.digits),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _methodController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 400,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.description),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            readOnly: widget.readOnlyAmount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Importe recibido',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _methodController,
            decoration: const InputDecoration(
              labelText: 'Método de pago',
              hintText: 'cash, transfer, card...',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _submit, child: Text(widget.actionLabel)),
    ],
  );

  void _submit() {
    try {
      final amount = _parseMinor(_amountController.text, widget.digits);
      final method = _methodController.text.trim();

      if (amount < 0 || method.isEmpty) {
        throw const FormatException('El importe y el método son obligatorios.');
      }

      Navigator.pop(
        context,
        _PaymentEntry(amountMinorUnits: amount, method: method),
      );
    } catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Datos no válidos: $error')));
    }
  }
}

class _RefundEntryDialog extends StatefulWidget {
  const _RefundEntryDialog({
    required this.currencies,
    required this.initialCurrencyCode,
  });

  final List<currency_domain.Currency> currencies;
  final String initialCurrencyCode;

  @override
  State<_RefundEntryDialog> createState() => _RefundEntryDialogState();
}

class _RefundEntryDialogState extends State<_RefundEntryDialog> {
  late final TextEditingController _amountController;
  late final TextEditingController _methodController;
  late final TextEditingController _referenceController;
  late final TextEditingController _notesController;

  late String _currencyCode;

  currency_domain.Currency get _selectedCurrency => widget.currencies
      .firstWhere((currency) => currency.code == _currencyCode);

  @override
  void initState() {
    super.initState();

    _currencyCode = widget.initialCurrencyCode;
    final currency = widget.currencies.firstWhere(
      (item) => item.code == _currencyCode,
    );

    _amountController = TextEditingController(
      text: _formatMajor(0, currency.decimalDigits),
    );
    _methodController = TextEditingController(text: 'cash');
    _referenceController = TextEditingController();
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _methodController.dispose();
    _referenceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Registrar devolución'),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Registra el importe realmente devuelto. '
              'La conversión a la moneda de la venta se calculará '
              'con la tasa histórica correspondiente.',
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _currencyCode,
              decoration: const InputDecoration(
                labelText: 'Moneda de devolución',
                border: OutlineInputBorder(),
              ),
              items: widget.currencies
                  .map(
                    (currency) => DropdownMenuItem<String>(
                      value: currency.code,
                      child: Text('${currency.code} · ${currency.name}'),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;

                final nextCurrency = widget.currencies.firstWhere(
                  (item) => item.code == value,
                );

                setState(() {
                  _currencyCode = value;
                  _amountController.text = _formatMajor(
                    0,
                    nextCurrency.decimalDigits,
                  );
                });
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Importe devuelto (${_selectedCurrency.code})',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _methodController,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: 'Método de devolución',
                hintText: 'cash, transfer, card...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _referenceController,
              decoration: const InputDecoration(
                labelText: 'Referencia (opcional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notas (opcional)',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _submit,
        child: const Text('Registrar devolución'),
      ),
    ],
  );

  void _submit() {
    try {
      final amount = _parseMinor(
        _amountController.text,
        _selectedCurrency.decimalDigits,
      );

      final method = _methodController.text.trim();
      final reference = _referenceController.text.trim();
      final notes = _notesController.text.trim();

      if (amount <= 0) {
        throw const FormatException('El importe debe ser mayor que cero.');
      }

      if (method.isEmpty) {
        throw const FormatException('El método de devolución es obligatorio.');
      }

      if (method.length > 40) {
        throw const FormatException(
          'El método no puede superar los 40 caracteres.',
        );
      }

      Navigator.pop(
        context,
        _RefundEntry(
          amountMinorUnits: amount,
          currencyCode: _currencyCode,
          method: method,
          reference: reference.isEmpty ? null : reference,
          notes: notes.isEmpty ? null : notes,
        ),
      );
    } catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Datos no válidos: $error')));
    }
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final SaleStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      SaleStatus.confirmed => ('Confirmada', Colors.green),
      SaleStatus.cancelled => ('Cancelada', Colors.red),
      _ => ('Borrador', Colors.orange),
    };

    return Chip(
      label: Text(label),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide.none,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: emphasized
                ? const TextStyle(fontWeight: FontWeight.bold)
                : null,
          ),
        ),
        Text(
          value,
          style: emphasized
              ? Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)
              : null,
        ),
      ],
    ),
  );
}

int _parseMinor(String value, int digits) {
  final parsed = Decimal.parse(value.trim().replaceAll(',', '.'));

  var factor = 1;
  for (var i = 0; i < digits; i++) {
    factor *= 10;
  }

  return (parsed * Decimal.fromInt(factor)).round().toBigInt().toInt();
}

String _formatMajor(int minor, int digits) {
  var factor = 1;
  for (var i = 0; i < digits; i++) {
    factor *= 10;
  }

  final whole = minor ~/ factor;
  final fraction = (minor % factor).toString().padLeft(digits, '0');

  return digits == 0 ? '$whole' : '$whole.$fraction';
}

String _money(int amount, String code, currency_domain.Currency? currency) {
  final digits = currency?.decimalDigits ?? 2;
  return '${currency?.symbol ?? code} ${_formatMajor(amount, digits)}';
}

int _digitsFor(String code, List<currency_domain.Currency> currencies) {
  final matches = currencies.where((item) => item.code == code);
  return matches.isEmpty ? 2 : matches.first.decimalDigits;
}

String _quantity(int milli) {
  final whole = milli ~/ 1000;
  final fraction = (milli % 1000).toString().padLeft(3, '0');

  return fraction == '000'
      ? '$whole'
      : '$whole.${fraction.replaceFirst(RegExp(r'0+$'), '')}';
}

String _date(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/'
    '${value.month.toString().padLeft(2, '0')}/'
    '${value.year}';
