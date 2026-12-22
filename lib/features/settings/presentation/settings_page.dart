import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/domain/entities/currency.dart';
import '../../../core/providers/database_provider.dart';
import '../data/database_backup_service.dart';
import '../data/database_export_service.dart';
import 'providers/settings_providers.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  String? _selectedCurrency;
  bool _isExporting = false;
  bool _isBackingUp = false;

  bool get _isBusy => _isExporting || _isBackingUp;

  Future<void> _showCurrencyForm([Currency? currency]) async {
    var codeValue = currency?.code ?? '';
    var nameValue = currency?.name ?? '';
    var symbolValue = currency?.symbol ?? '';
    var digits = currency?.decimalDigits ?? 2;
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(currency == null ? 'Registrar moneda' : 'Editar moneda'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      initialValue: codeValue,
                      onChanged: (value) => codeValue = value,
                      enabled: currency == null,
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 3,
                      decoration: const InputDecoration(
                        labelText: 'Código (ISO de 3 letras)',
                        counterText: '',
                      ),
                      validator: (v) =>
                          v == null ||
                              !RegExp(r'^[A-Za-z]{3}$').hasMatch(v.trim())
                          ? 'Usa exactamente tres letras.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: nameValue,
                      onChanged: (value) => nameValue = value,
                      maxLength: 60,
                      decoration: const InputDecoration(labelText: 'Nombre'),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Campo obligatorio.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: symbolValue,
                      onChanged: (value) => symbolValue = value,
                      maxLength: 8,
                      decoration: const InputDecoration(labelText: 'Símbolo'),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Campo obligatorio.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: digits,
                      decoration: const InputDecoration(labelText: 'Decimales'),
                      items: [
                        for (var i = 0; i <= 4; i++)
                          DropdownMenuItem(value: i, child: Text('$i')),
                      ],
                      onChanged: (value) =>
                          setDialogState(() => digits = value ?? 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        if (currency == null) {
          await ref
              .read(createCurrencyProvider)
              .execute(
                code: codeValue,
                name: nameValue,
                symbol: symbolValue,
                decimalDigits: digits,
              );

          final currencies = await ref
              .read(getCurrenciesProvider)
              .execute()
              .first;

          if (currencies.where((c) => c.isBase).isEmpty) {
            await ref.read(setBaseCurrencyProvider).execute(codeValue);
          }
        } else {
          await ref
              .read(updateCurrencyProvider)
              .execute(
                code: currency.code,
                name: nameValue,
                symbol: symbolValue,
                decimalDigits: digits,
              );
        }

        if (!mounted) return;

        _message(
          currency == null ? 'Moneda registrada.' : 'Moneda actualizada.',
        );
      } catch (error) {
        if (mounted) _message(_cleanError(error), isError: true);
      }
    }
  }

  Future<void> _setBase(Currency currency) async {
    try {
      await ref.read(setBaseCurrencyProvider).execute(currency.code);

      if (mounted) {
        _message('${currency.code} es ahora la moneda base.');
      }
    } catch (error) {
      if (mounted) _message(_cleanError(error), isError: true);
    }
  }

  Future<void> _toggleActive(Currency currency) async {
    try {
      await ref
          .read(setCurrencyActiveProvider)
          .execute(currency.code, !currency.isActive);
    } catch (error) {
      if (mounted) _message(_cleanError(error), isError: true);
    }
  }

  Future<void> _showRateForm(Currency currency) async {
    var rateValue = '';
    DateTime effectiveAt = DateTime.now();
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Tasa de cambio · ${currency.code}'),
          content: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: rateValue,
                    onChanged: (value) => rateValue = value,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText:
                          'Unidades de moneda base por 1 ${currency.code}',
                      hintText: 'Ej. 400.00',
                    ),
                    validator: (v) {
                      final value = Decimal.tryParse(
                        (v ?? '').trim().replaceAll(',', '.'),
                      );

                      return value == null || value <= Decimal.zero
                          ? 'Introduce una tasa mayor que cero.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Fecha de vigencia'),
                    subtitle: Text(
                      DateFormat('dd/MM/yyyy').format(effectiveAt),
                    ),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: () async {
                      final selected = await showDatePicker(
                        context: context,
                        initialDate: effectiveAt,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );

                      if (selected != null) {
                        setDialogState(
                          () => effectiveAt = DateTime(
                            selected.year,
                            selected.month,
                            selected.day,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Registrar'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        await ref
            .read(registerExchangeRateProvider)
            .execute(
              currencyCode: currency.code,
              rateToBase: Decimal.parse(rateValue.trim().replaceAll(',', '.')),
              effectiveAt: effectiveAt,
            );

        if (mounted) _message('Tasa registrada.');
      } catch (error) {
        if (mounted) _message(_cleanError(error), isError: true);
      }
    }
  }

  Future<void> _exportData() async {
    if (_isBusy) return;

    setState(() => _isExporting = true);

    try {
      final database = ref.read(appDatabaseProvider);
      final exportService = DatabaseExportService(database);

      final jsonContent = await exportService.createJsonExport();

      if (!mounted) return;

      final now = DateTime.now();
      final fileName =
          'gestion_comercial_${DateFormat('yyyyMMdd_HHmmss').format(now)}';

      final savedPath = await FileSaver.instance.saveAs(
        name: fileName,
        bytes: Uint8List.fromList(utf8.encode(jsonContent)),
        fileExtension: 'json',
        mimeType: MimeType.custom,
        customMimeType: 'application/json',
        dialogTitle: 'Guardar exportación de datos',
      );

      if (!mounted) return;

      if (savedPath == null || savedPath.trim().isEmpty) {
        return;
      }

      _message('Exportación guardada correctamente.');
    } catch (error) {
      if (mounted) {
        _message(
          'No se pudo exportar la información: ${_cleanError(error)}',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _backupDatabase() async {
    if (_isBusy) return;

    setState(() => _isBackingUp = true);

    File? temporaryBackup;
    Object? cleanupError;

    try {
      final database = ref.read(appDatabaseProvider);
      final backupService = DatabaseBackupService(database);

      temporaryBackup = await backupService.createBackupFile();

      if (!mounted) return;

      final now = DateTime.now();
      final fileName =
          'gestion_comercial_respaldo_${DateFormat('yyyyMMdd_HHmmss').format(now)}';

      final savedLocation = await FileSaver.instance.saveAs(
        name: fileName,
        filePath: temporaryBackup.path,
        fileExtension: 'sqlite',
        mimeType: MimeType.custom,
        customMimeType: 'application/vnd.sqlite3',
        dialogTitle: 'Guardar respaldo de base de datos',
      );

      if (!mounted) return;

      if (savedLocation == null || savedLocation.trim().isEmpty) {
        _message('Guardado del respaldo cancelado.');
        return;
      }

      _message('Respaldo de base de datos guardado correctamente.');
    } catch (error) {
      if (mounted) {
        _message(
          'No se pudo crear el respaldo: ${_cleanError(error)}',
          isError: true,
        );
      }
    } finally {
      if (temporaryBackup != null) {
        try {
          if (await temporaryBackup.exists()) {
            await temporaryBackup.delete();
          }
        } catch (error) {
          cleanupError = error;
        }
      }

      if (mounted) {
        setState(() => _isBackingUp = false);

        if (cleanupError != null) {
          _message(
            'No se pudo eliminar el archivo temporal del respaldo: '
            '${_cleanError(cleanupError)}',
            isError: true,
          );
        }
      }
    }
  }

  void _message(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  String _cleanError(Object error) => error
      .toString()
      .replaceFirst('StateError: ', '')
      .replaceFirst('ArgumentError: ', '');

  @override
  Widget build(BuildContext context) {
    final currenciesAsync = ref.watch(settingsCurrenciesProvider);

    return Scaffold(
      body: currenciesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) =>
            Center(child: Text('No se pudieron cargar las monedas: $error')),
        data: (currencies) {
          final active = currencies.where((c) => c.isActive).toList();

          Currency? selected;

          for (final currency in active) {
            if (currency.code == _selectedCurrency) selected = currency;
          }

          selected ??= active.isNotEmpty ? active.first : null;

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Monedas y tasas de cambio',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Administra las monedas utilizadas en compras y ventas.',
                      ),
                    ],
                  ),
                  FilledButton.icon(
                    onPressed: () => _showCurrencyForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Nueva moneda'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (currencies.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(Icons.currency_exchange, size: 44),
                        const SizedBox(height: 12),
                        const Text(
                          'Todavía no hay monedas registradas',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Registra la primera moneda. Se establecerá como moneda base automáticamente.',
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => _showCurrencyForm(),
                          child: const Text('Registrar primera moneda'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Text(
                          'Monedas registradas',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      for (final currency in currencies)
                        _currencyTile(currency),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tasas de cambio',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  if (active.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: selected?.code,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Moneda'),
                      items: [
                        for (final c in active)
                          DropdownMenuItem(
                            value: c.code,
                            child: Text(
                              '${c.code} · ${c.name}',
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _selectedCurrency = value),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              if (selected == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'Registra y activa una moneda para administrar sus tasas.',
                    ),
                  ),
                )
              else if (selected.isBase)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'La moneda base utiliza una tasa fija de 1. No necesita registros de cambio.',
                    ),
                  ),
                )
              else
                _ratesPanel(selected),
              const SizedBox(height: 24),
              _exportSection(),
            ],
          );
        },
      ),
    );
  }

  Widget _exportSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.file_download_outlined),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Exportación de datos',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Genera un archivo JSON con los registros de todas las tablas '
              'de la aplicación. Podrás elegir dónde guardarlo.',
            ),
            const SizedBox(height: 8),
            const Text(
              'La exportación no modifica ni elimina información de la base de datos.',
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isBusy ? null : _exportData,
              icon: _isExporting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_alt),
              label: Text(
                _isExporting ? 'Generando exportación...' : 'Exportar datos',
              ),
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            const Row(
              children: [
                Icon(Icons.backup_outlined),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Respaldo de base de datos',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Crea una copia SQLite completa, incluyendo la estructura, '
              'los índices y los mecanismos de protección de la base de datos. '
              'Podrás elegir dónde guardarla.',
            ),
            const SizedBox(height: 8),
            const Text(
              'El proceso no modifica la base de datos activa. '
              'Esta opción crea respaldos; no restaura copias.',
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isBusy ? null : _backupDatabase,
              icon: _isBackingUp
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.backup_outlined),
              label: Text(
                _isBackingUp ? 'Creando respaldo...' : 'Crear respaldo SQLite',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _currencyTile(Currency currency) => ListTile(
    leading: CircleAvatar(child: Text(currency.code.substring(0, 1))),
    title: Text('${currency.code} · ${currency.name}'),
    subtitle: Text(
      'Símbolo: ${currency.symbol}  ·  ${currency.decimalDigits} decimales${currency.isBase ? '  ·  Moneda base' : ''}${!currency.isActive ? '  ·  Inactiva' : ''}',
    ),
    isThreeLine: false,
    trailing: Wrap(
      spacing: 0,
      children: [
        if (!currency.isBase && currency.isActive)
          IconButton(
            tooltip: 'Establecer como base',
            onPressed: () => _setBase(currency),
            icon: const Icon(Icons.star_outline),
          ),
        IconButton(
          tooltip: 'Editar',
          onPressed: () => _showCurrencyForm(currency),
          icon: const Icon(Icons.edit_outlined),
        ),
        IconButton(
          tooltip: currency.isActive ? 'Desactivar' : 'Activar',
          onPressed: currency.isBase ? null : () => _toggleActive(currency),
          icon: Icon(currency.isActive ? Icons.toggle_on : Icons.toggle_off),
        ),
      ],
    ),
  );

  Widget _ratesPanel(Currency currency) {
    final ratesAsync = ref.watch(currencyRatesProvider(currency.code));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Historial registrado',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _showRateForm(currency),
                  icon: const Icon(Icons.add),
                  label: const Text('Nueva tasa'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ratesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, s) => Text('Error al cargar tasas: $e'),
              data: (rates) => rates.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('No hay tasas registradas para esta moneda.'),
                    )
                  : Column(
                      children: [
                        for (final rate in rates)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.trending_up),
                            title: Text(
                              '1 ${currency.code} = ${rate.rateToBase} unidades de moneda base',
                            ),
                            subtitle: Text(
                              'Vigente desde ${DateFormat('dd/MM/yyyy').format(rate.effectiveAt)}',
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
