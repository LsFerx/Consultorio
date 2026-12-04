import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../utils/format.dart';
import '../widgets/app_shell.dart';
import '../widgets/common.dart';

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  final _concepto = TextEditingController();
  DateTime _date = dateOnly(DateTime.now());
  final _amount = TextEditingController();
  String? _categoria;
  final _obs = TextEditingController();
  final _search = TextEditingController();

  @override
  void dispose() {
    for (final c in [_concepto, _amount, _obs, _search]) {
      c.dispose();
    }
    super.dispose();
  }

  void _clear() {
    setState(() {
      _concepto.clear();
      _amount.clear();
      _obs.clear();
      _categoria = null;
      _date = dateOnly(DateTime.now());
    });
  }

  Future<void> _save() async {
    final amount = parseAmount(_amount.text);
    if (_concepto.text.trim().isEmpty) {
      showSnack(context, 'Escribe el concepto del gasto');
      return;
    }
    if (amount == null || amount <= 0) {
      showSnack(context, 'Escribe un monto válido');
      return;
    }
    final category = _categoria;
    if (category == null) {
      showSnack(context, 'Selecciona una categoría');
      return;
    }
    try {
      await appState.addExpense(
        Expense(
          id: '',
          concepto: _concepto.text.trim(),
          date: _date,
          amount: amount,
          categoria: category,
          observaciones: _obs.text.trim(),
        ),
      );
      if (!mounted) return;
      _clear();
      showSnack(context, 'Egreso registrado');
    } catch (error) {
      if (mounted) showSnack(context, 'No se pudo registrar el egreso: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      section: NavSection.reportes,
      child: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final q = _search.text.trim().toLowerCase();
          final list =
              appState.expenses
                  .where(
                    (e) =>
                        q.isEmpty ||
                        e.concepto.toLowerCase().contains(q) ||
                        e.categoria.toLowerCase().contains(q),
                  )
                  .toList()
                ..sort((a, b) => b.date.compareTo(a.date));
          final total = list.fold<double>(0, (s, e) => s + e.amount);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: () =>
                    Navigator.of(context)
                        .pushNamedAndRemoveUntil('/reportes', (r) => false),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Reportes financieros'),
              ),
              const PageHeader(title: 'Registro de egresos'),
              TwoCols(
                leftFlex: 5,
                rightFlex: 6,
                left: Panel(
                  title: 'Nuevo egreso',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LabeledField(
                        label: 'Concepto',
                        child: TextField(
                          controller: _concepto,
                          decoration: inputDeco('Descripción del gasto'),
                        ),
                      ),
                      TwoCols(
                        gap: 12,
                        breakpoint: 420,
                        left: LabeledField(
                          label: 'Fecha',
                          child: DateField(
                            value: _date,
                            onChanged: (d) =>
                                setState(() => _date = d ?? _date),
                          ),
                        ),
                        right: LabeledField(
                          label: 'Monto (\$)',
                          child: TextField(
                            controller: _amount,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: inputDeco('0.00'),
                          ),
                        ),
                      ),
                      LabeledField(
                        label: 'Categoría',
                        child: DropdownButtonFormField<String>(
                          value: _categoria,
                          decoration: inputDeco('Seleccionar categoría'),
                          items: [
                            for (final c in appState.expenseCategoryIds.keys)
                              DropdownMenuItem(value: c, child: Text(c)),
                          ],
                          onChanged: (v) => setState(() => _categoria = v),
                        ),
                      ),
                      LabeledField(
                        label: 'Observaciones (opcional)',
                        child: TextField(
                          controller: _obs,
                          minLines: 2,
                          maxLines: 4,
                          decoration: inputDeco('Notas del gasto'),
                        ),
                      ),
                      FormButtons(
                        onCancel: _clear,
                        onSave: _save,
                        saveLabel: 'Guardar egreso',
                      ),
                    ],
                  ),
                ),
                right: Panel(
                  title: 'Historial de egresos',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LabeledField(
                        label: 'Buscar o filtrar',
                        child: TextField(
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          decoration: inputDeco('Concepto o categoría'),
                        ),
                      ),
                      SimpleTable(
                        headers: const [
                          'Fecha',
                          'Concepto',
                          'Categoría',
                          'Monto',
                        ],
                        flex: const [2, 4, 3, 2],
                        minWidth: 480,
                        emptyText: 'Aún no hay egresos registrados.',
                        rows: [
                          for (final e in list)
                            [
                              Text(fmtShortDate(e.date)),
                              Text(e.concepto),
                              Text(e.categoria),
                              Text(
                                fmtMoney(e.amount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'Total mostrado: ${fmtMoney(total)}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
