import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_shell.dart';
import '../widgets/common.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      child: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final now = DateTime.now();
          final monday = weekStart(now);
          final sunday = DateTime(monday.year, monday.month, monday.day + 7);
          final activos = appState.patients
              .where((p) => p.estatus == 'Activo')
              .length;
          final sesionesSemana = appState.appointments
              .where(
                (a) => !a.start.isBefore(monday) && a.start.isBefore(sunday),
              )
              .length;
          var ingresosMes = 0.0;
          for (final p in appState.payments) {
            if (p.estado == 'pagado' &&
                p.date.year == now.year &&
                p.date.month == now.month) {
              ingresosMes += p.amount;
            }
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(
                title: 'Inicio',
                subtitle: 'Accesos rápidos y resumen',
              ),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _Stat(label: 'Consultantes activos', value: '$activos'),
                  _Stat(
                    label: 'Sesiones esta semana',
                    value: '$sesionesSemana',
                  ),
                  _Stat(
                    label:
                        'Ingresos de ${monthNames[now.month - 1].toLowerCase()}',
                    value: fmtMoney(ingresosMes),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _HomeCard(
                    icon: Icons.people_alt_outlined,
                    title: 'Pacientes',
                    text: 'Ver la lista y abrir expedientes',
                    button: 'Abrir',
                    onTap: () => Navigator.of(context).pushNamed('/pacientes'),
                  ),
                  _HomeCard(
                    icon: Icons.calendar_month_outlined,
                    title: 'Calendario',
                    text: 'Revisar las sesiones de la semana',
                    button: 'Abrir',
                    onTap: () => Navigator.of(context).pushNamed('/calendario'),
                  ),
                  _HomeCard(
                    icon: Icons.person_add_alt_1_outlined,
                    title: 'Nuevo paciente',
                    text: 'Dar de alta a un consultante',
                    button: '+ Nuevo',
                    onTap: () =>
                        Navigator.of(context).pushNamed('/pacientes/nuevo'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeCard extends StatelessWidget {
  const _HomeCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.button,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String text;
  final String button;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 320,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.teal, size: 30),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 18),
          FilledButton(
            style: filledStyle,
            onPressed: onTap,
            child: Text(button),
          ),
        ],
      ),
    );
  }
}
