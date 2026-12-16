import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../domain/financial_summary.dart';
import '../domain/sales_evolution.dart';
import 'providers/reports_providers.dart';

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  late DateTime _startDate;
  late DateTime _endDate;

  SalesEvolutionGranularity _granularity =
      SalesEvolutionGranularity.day;

  @override
  void initState() {
    super.initState();

    final today = DateTime.now();

    _startDate = DateTime(today.year, today.month, 1);
    _endDate = DateTime(today.year, today.month, today.day);

    ref.invalidate(financialSummaryProvider(_selectedRange));
  }

  FinancialSummaryDateRange get _selectedRange => (
        start: _startDate,
        end: _endDate,
      );

  SalesEvolutionParameters get _selectedEvolutionParameters => (
        start: _startDate,
        end: _endDate,
        granularity: _granularity,
      );

  Future<void> _selectStartDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: _endDate,
      helpText: 'Seleccionar fecha inicial',
    );

    if (selected != null && mounted) {
      setState(() {
        _startDate = DateTime(
          selected.year,
          selected.month,
          selected.day,
        );
      });
    }
  }

  Future<void> _selectEndDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: _startDate,
      lastDate: DateTime(2100),
      helpText: 'Seleccionar fecha final',
    );

    if (selected != null && mounted) {
      setState(() {
        _endDate = DateTime(
          selected.year,
          selected.month,
          selected.day,
        );
      });
    }
  }

  String _formatAmount(
    int amountMinorUnits,
    FinancialSummary summary,
  ) {
    final decimalDigits = summary.baseCurrencyDecimalDigits;
    final factor = _minorUnitFactor(decimalDigits);

    return NumberFormat.currency(
      locale: 'es',
      symbol: '${summary.baseCurrencySymbol} ',
      decimalDigits: decimalDigits,
    ).format(amountMinorUnits / factor);
  }

  String _formatEvolutionAmount(
    int amountMinorUnits,
    SalesEvolution evolution,
  ) {
    final decimalDigits = evolution.baseCurrencyDecimalDigits;
    final factor = _minorUnitFactor(decimalDigits);

    return NumberFormat.currency(
      locale: 'es',
      symbol: '${evolution.baseCurrencySymbol} ',
      decimalDigits: decimalDigits,
    ).format(amountMinorUnits / factor);
  }

  int _minorUnitFactor(int decimalDigits) {
    var factor = 1;

    for (var i = 0; i < decimalDigits; i++) {
      factor *= 10;
    }

    return factor;
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(
      financialSummaryProvider(_selectedRange),
    );

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildHeader(context),
          const SizedBox(height: 20),
          _buildDateFilters(context),
          const SizedBox(height: 20),
          summaryAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, stackTrace) => _buildError(
              context,
              error,
            ),
            data: (summary) => _buildSummary(
              context,
              summary,
            ),
          ),
          const SizedBox(height: 24),
          _buildSalesEvolution(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Informes',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'Consulta las operaciones y la evolución comercial '
          'del período seleccionado.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }

  Widget _buildDateFilters(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Período del informe',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _selectStartDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    'Desde: ${dateFormat.format(_startDate)}',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _selectEndDate,
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    'Hasta: ${dateFormat.format(_endDate)}',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(
    BuildContext context,
    FinancialSummary summary,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Indicadores financieros',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth >= 900
                ? 280.0
                : constraints.maxWidth >= 600
                    ? 240.0
                    : constraints.maxWidth;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: width,
                  child: _MetricCard(
                    title: 'Ventas confirmadas',
                    value: _formatAmount(
                      summary.salesTotalBaseMinorUnits,
                      summary,
                    ),
                    subtitle:
                        '${summary.confirmedSalesCount} operaciones',
                    icon: Icons.point_of_sale_outlined,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _MetricCard(
                    title: 'Compras confirmadas',
                    value: _formatAmount(
                      summary.purchasesTotalBaseMinorUnits,
                      summary,
                    ),
                    subtitle:
                        '${summary.confirmedPurchasesCount} operaciones',
                    icon: Icons.shopping_cart_outlined,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _MetricCard(
                    title: 'Cobros recibidos',
                    value: _formatAmount(
                      summary.collectionsBaseMinorUnits,
                      summary,
                    ),
                    icon: Icons.payments_outlined,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _MetricCard(
                    title: 'Devoluciones',
                    value: _formatAmount(
                      summary.refundsBaseMinorUnits,
                      summary,
                    ),
                    icon: Icons.assignment_return_outlined,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _MetricCard(
                    title: 'Pagos a proveedores',
                    value: _formatAmount(
                      summary.supplierPaymentsBaseMinorUnits,
                      summary,
                    ),
                    icon: Icons.local_shipping_outlined,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _MetricCard(
                    title: 'Flujo neto de efectivo',
                    value: _formatAmount(
                      summary.netCashFlowBaseMinorUnits,
                      summary,
                    ),
                    icon: Icons.account_balance_wallet_outlined,
                    emphasized: true,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'El flujo neto de efectivo representa los cobros '
                    'menos las devoluciones y los pagos a proveedores '
                    'registrados en el período. No equivale al beneficio '
                    'económico del negocio.',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSalesEvolution(BuildContext context) {
    final evolutionAsync = ref.watch(
      salesEvolutionProvider(_selectedEvolutionParameters),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Evolución de ventas',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'Importes de ventas confirmadas, agrupados por período '
          'y convertidos a la moneda base.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 12),
        _buildGranularitySelector(context),
        const SizedBox(height: 12),
        evolutionAsync.when(
          loading: () => const Card(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          ),
          error: (error, stackTrace) => _buildEvolutionError(
            context,
            error,
          ),
          data: (evolution) => _buildEvolutionChart(
            context,
            evolution,
          ),
        ),
      ],
    );
  }

  Widget _buildGranularitySelector(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(
          label: const Text('Diaria'),
          selected: _granularity == SalesEvolutionGranularity.day,
          onSelected: (selected) {
            if (selected) {
              setState(() {
                _granularity = SalesEvolutionGranularity.day;
              });
            }
          },
        ),
        ChoiceChip(
          label: const Text('Semanal'),
          selected: _granularity == SalesEvolutionGranularity.week,
          onSelected: (selected) {
            if (selected) {
              setState(() {
                _granularity = SalesEvolutionGranularity.week;
              });
            }
          },
        ),
        ChoiceChip(
          label: const Text('Mensual'),
          selected: _granularity == SalesEvolutionGranularity.month,
          onSelected: (selected) {
            if (selected) {
              setState(() {
                _granularity = SalesEvolutionGranularity.month;
              });
            }
          },
        ),
      ],
    );
  }

  Widget _buildEvolutionChart(
    BuildContext context,
    SalesEvolution evolution,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    final maximumTotal = evolution.points.fold<int>(
      0,
      (maximum, point) => point.totalBaseMinorUnits > maximum
          ? point.totalBaseMinorUnits
          : maximum,
    );

    final dateFormat = evolution.granularity ==
            SalesEvolutionGranularity.month
        ? DateFormat('MMM yy', 'es')
        : DateFormat('dd/MM');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _formatEvolutionAmount(
                evolution.totalBaseMinorUnits,
                evolution,
              ),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              '${evolution.totalSalesCount} ventas confirmadas',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 20),
            if (maximumTotal == 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text(
                    'No hay ventas confirmadas en este período.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final point in evolution.points)
                      _buildEvolutionBar(
                        context,
                        point,
                        maximumTotal,
                        dateFormat,
                        colorScheme,
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Text(
              'Cada barra representa el importe vendido en el período. '
              'El número superior indica la cantidad de operaciones.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEvolutionBar(
    BuildContext context,
    SalesEvolutionPoint point,
    int maximumTotal,
    DateFormat dateFormat,
    ColorScheme colorScheme,
  ) {
    final ratio = point.totalBaseMinorUnits / maximumTotal;
    final barHeight = 140.0 * ratio;

    return SizedBox(
      width: 64,
      child: Tooltip(
        message: '${dateFormat.format(point.periodStart)}\n'
            '${point.salesCount} ventas\n'
            '${point.totalBaseMinorUnits} unidades menores',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              '${point.salesCount}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 140,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: barHeight < 3 ? 3 : barHeight,
                  width: 28,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              dateFormat.format(point.periodStart),
              style: Theme.of(context).textTheme.labelSmall,
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEvolutionError(
    BuildContext context,
    Object error,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline,
              size: 40,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            const Text(
              'No se pudo cargar la evolución de ventas',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {
                ref.invalidate(
                  salesEvolutionProvider(
                    _selectedEvolutionParameters,
                  ),
                );
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline,
              size: 40,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            const Text(
              'No se pudo cargar el informe',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {
                ref.invalidate(
                  financialSummaryProvider(_selectedRange),
                );
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    this.subtitle,
    this.emphasized = false,
  });

  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      color: emphasized ? colorScheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: emphasized
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: emphasized
                              ? colorScheme.onPrimaryContainer
                              : null,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: emphasized
                        ? colorScheme.onPrimaryContainer
                        : null,
                  ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
