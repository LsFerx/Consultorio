import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common.dart';

class PatientsPage extends StatefulWidget {
  const PatientsPage({super.key});

  @override
  State<PatientsPage> createState() => _PatientsPageState();
}

class _PatientsPageState extends State<PatientsPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'Activo':
        return AppColors.green;
      case 'En pausa':
        return AppColors.orange;
      default:
        return AppColors.muted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      section: NavSection.pacientes,
      child: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final q = _search.text.trim().toLowerCase();
          final list = appState.patients
              .where(
                (p) =>
                    q.isEmpty ||
                    p.nombre.toLowerCase().contains(q) ||
                    p.contacto.toLowerCase().contains(q) ||
                    (p.correo?.toLowerCase().contains(q) ?? false),
              )
              .toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                title: 'Lista de pacientes',
                trailing: FilledButton(
                  style: filledStyle,
                  onPressed: () =>
                      Navigator.of(context).pushNamed('/pacientes/nuevo'),
                  child: const Text('+ Nuevo paciente'),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: inputDeco('Buscar consultante')
                      .copyWith(prefixIcon: const Icon(Icons.search)),
                ),
              ),
              const SizedBox(height: 16),
              SimpleTable(
                headers: const ['Consultante', 'Estatus', 'Acciones'],
                flex: const [4, 2, 3],
                emptyText: 'No hay consultantes que coincidan.',
                rows: [
                  for (final p in list)
                    [
                      Text(
                        p.nombre,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: StatusChip(
                          p.estatus,
                          color: _statusColor(p.estatus),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton(
                          style: outlinedSmallStyle,
                          onPressed: () =>
                              Navigator.of(context)
                                  .pushNamed('/expediente', arguments: p.id),
                          child: const Text('Abrir expediente'),
                        ),
                      ),
                    ],
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
