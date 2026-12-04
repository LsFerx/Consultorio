import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_shell.dart';
import '../widgets/bar_chart.dart';
import '../widgets/common.dart';
import '../models/models.dart';

class _Movement {
  _Movement(this.date, this.isIncome, this.detail, this.amount);
  final DateTime date;
  final bool isIncome;
  final String detail;
  final double amount;
}

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  // Valores del formulario
  String _period = 'Semanal';
  DateTime _ref = dateOnly(DateTime.now());
  // Valores aplicados con «Consultar»
  String _appliedPeriod = 'Semanal';
  DateTime _appliedRef = dateOnly(DateTime.now());

  void _apply() {
    setState(() {
      _appliedPeriod = _period;
      _appliedRef = _ref;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      section: NavSection.reportes,
      child: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final weekly = _appliedPeriod == 'Semanal';
          final DateTime start;
          final DateTime end;
          final List<String> labels;
          if (weekly) {
            start = weekStart(_appliedRef);
            end = DateTime(start.year, start.month, start.day + 6);
            labels = weekdayShort;
          } else {
            start = DateTime(_appliedRef.year, _appliedRef.month, 1);
            end = DateTime(_appliedRef.year, _appliedRef.month + 1, 0);
            final weeks = ((end.day - 1) ~/ 7) + 1;
            labels = [for (var i = 1; i <= weeks; i++) 'Sem. $i'];
          }
          bool inRange(DateTime d) {
            final x = dateOnly(d);
            return !x.isBefore(start) && !x.isAfter(end);
          }

          int bucket(DateTime d) => weekly ? d.weekday - 1 : (d.day - 1) ~/ 7;

          final income = List<double>.filled(labels.length, 0);
          final expenses = List<double>.filled(labels.length, 0);
          final movements = <_Movement>[];
          var totalIn = 0.0;
          var totalOut = 0.0;
          for (final p in appState.payments) {
            if (!inRange(p.date) || p.estado != 'pagado') continue;
            income[bucket(p.date)] += p.amount;
            totalIn += p.amount;
            movements.add(
              _Movement(
                p.date,
                true,
                '${appState.patientName(p.patientId)} · ${p.metodo.label}',
                p.amount,
              ),
            );
          }
          for (final e in appState.expenses) {
            if (!inRange(e.date)) continue;
            expenses[bucket(e.date)] += e.amount;
            totalOut += e.amount;
            movements.add(
              _Movement(
                e.date,
                false,
                '${e.concepto} · ${e.categoria}',
                e.amount,
              ),
            );
          }
          movements.sort((a, b) => b.date.compareTo(a.date));
          final balance = totalIn - totalOut;
          final rangeText = weekly
              ? '${fmtDate(start)} al ${fmtDate(end)}'
              : fmtMonth(start);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                title: 'Reportes financieros',
                subtitle: 'Periodo consultado: $rangeText',
                trailing: FilledButton(
                  style: filledStyle,
                  onPressed: () => Navigator.of(context).pushNamed('/egresos'),
                  child: const Text('+ Registrar egreso'),
                ),
              ),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  SizedBox(
                    width: 220,
                    child: LabeledField(
                      label: 'Periodo',
                      child: DropdownButtonFormField<String>(
                        value: _period,
                        decoration: inputDeco(),
                        items: const ['Semanal', 'Mensual']
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _period = v ?? 'Semanal'),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 240,
                    child: LabeledField(
                      label: 'Fecha de referencia',
                      child: DateField(
                        value: _ref,
                        onChanged: (d) => setState(() => _ref = d ?? _ref),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: FilledButton(
                      style: filledStyle,
                      onPressed: _apply,
                      child: const Text('Consultar'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _Summary(
                    label: 'Ingresos',
                    value: fmtMoney(totalIn),
                    color: AppColors.green,
                  ),
                  _Summary(
                    label: 'Egresos',
                    value: fmtMoney(totalOut),
                    color: AppColors.red,
                  ),
                  _Summary(
                    label: 'Balance',
                    value: fmtMoney(balance),
                    color: balance >= 0 ? AppColors.teal : AppColors.red,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TwoCols(
                leftFlex: 6,
                rightFlex: 5,
                left: Panel(
                  title: 'Ingresos vs. egresos',
                  child: IncomeExpenseChart(
                    labels: labels,
                    income: income,
                    expenses: expenses,
                  ),
                ),
                right: Panel(
                  title: 'Movimientos del periodo',
                  child: SimpleTable(
                    headers: const ['Fecha', 'Tipo', 'Detalle', 'Monto'],
                    flex: const [2, 2, 4, 2],
                    minWidth: 460,
                    emptyText: 'No hay movimientos en este periodo.',
                    rows: [
                      for (final m in movements)
                        [
                          Text(fmtShortDate(m.date)),
                          StatusChip(
                            m.isIncome ? 'Ingreso' : 'Egreso',
                            color: m.isIncome ? AppColors.green : AppColors.red,
                          ),
                          Text(
                            m.detail,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            fmtMoney(m.amount),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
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

class _Summary extends StatelessWidget {
  const _Summary({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
