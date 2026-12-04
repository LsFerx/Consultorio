import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../utils/format.dart';
import '../widgets/app_shell.dart';
import '../widgets/common.dart';

class PaymentsPage extends StatefulWidget {
  const PaymentsPage({super.key});

  @override
  State<PaymentsPage> createState() => _PaymentsPageState();
}

class _PaymentsPageState extends State<PaymentsPage> {
  String? _patientId;
  DateTime _date = dateOnly(DateTime.now());
  final _amount = TextEditingController();
  MetodoPago _metodo = MetodoPago.efectivo;
  final _search = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _search.dispose();
    super.dispose();
  }

  void _clear() {
    setState(() {
      _patientId = null;
      _date = dateOnly(DateTime.now());
      _amount.clear();
      _metodo = MetodoPago.efectivo;
    });
  }

  Future<void> _save() async {
    final amount = parseAmount(_amount.text);
    if (_patientId == null) {
      showSnack(context, 'Selecciona un consultante');
      return;
    }
    if (amount == null || amount <= 0) {
      showSnack(context, 'Escribe un monto válido');
      return;
    }
    try {
      await appState.addPayment(
        Payment(
          id: '',
          patientId: _patientId!,
          date: _date,
          amount: amount,
          metodo: _metodo,
        ),
      );
      if (!mounted) return;
      _clear();
      showSnack(context, 'Pago registrado');
    } catch (error) {
      if (mounted) showSnack(context, 'No se pudo registrar el pago: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      section: NavSection.pagos,
      child: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final q = _search.text.trim().toLowerCase();
          final list =
              appState.payments
                  .where(
                    (p) =>
                        q.isEmpty ||
                        appState
                            .patientName(p.patientId)
                            .toLowerCase()
                            .contains(q),
                  )
                  .toList()
                ..sort((a, b) => b.date.compareTo(a.date));
          final total = list
              .where((p) => p.estado == 'pagado')
              .fold<double>(0, (s, p) => s + p.amount);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(title: 'Registro de pagos'),
              TwoCols(
                leftFlex: 5,
                rightFlex: 6,
                left: Panel(
                  title: 'Nuevo pago',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LabeledField(
                        label: 'Consultante',
                        child: DropdownButtonFormField<String>(
                          value: _patientId,
                          decoration: inputDeco('Seleccionar consultante'),
                          items: [
                            for (final p in appState.patients)
                              DropdownMenuItem(
                                value: p.id,
                                child: Text(p.nombre),
                              ),
                          ],
                          onChanged: (v) => setState(() => _patientId = v),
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
                        label: 'Método de pago',
                        child: SegmentedButton<MetodoPago>(
                          segments: const <ButtonSegment<MetodoPago>>[
                            ButtonSegment<MetodoPago>(
                              value: MetodoPago.efectivo,
                              label: Text('Efectivo'),
                            ),
                            ButtonSegment<MetodoPago>(
                              value: MetodoPago.transferencia,
                              label: Text('Transferencia'),
                            ),
                          ],
                          selected: {_metodo},
                          showSelectedIcon: false,
                          onSelectionChanged: (s) =>
                              setState(() => _metodo = s.first),
                        ),
                      ),
                      const SizedBox(height: 6),
                      FormButtons(
                        onCancel: _clear,
                        onSave: _save,
                        saveLabel: 'Guardar pago',
                      ),
                    ],
                  ),
                ),
                right: Panel(
                  title: 'Historial de pagos',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LabeledField(
                        label: 'Buscar consultante',
                        child: TextField(
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          decoration: inputDeco('Nombre del consultante'),
                        ),
                      ),
                      SimpleTable(
                        headers: const [
                          'Fecha',
                          'Consultante',
                          'Método',
                          'Estado',
                          'Monto',
                        ],
                        flex: const [2, 3, 2, 2, 2],
                        minWidth: 480,
                        emptyText: 'Aún no hay pagos registrados.',
                        rows: [
                          for (final p in list)
                            [
                              Text(fmtShortDate(p.date)),
                              Text(appState.patientName(p.patientId)),
                              Text(p.metodo.label),
                              Text(p.estado),
                              Text(
                                fmtMoney(p.amount),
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
