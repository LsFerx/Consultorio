import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';

enum NavSection { pacientes, calendario, pagos, reportes }

class _NavItem {
  const _NavItem(this.section, this.label, this.route);
  final NavSection section;
  final String label;
  final String route;
}

/// Encabezado común (barra verde + menú superior) y contenedor de página.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child, this.section});
  final Widget child;
  final NavSection? section;

  static const List<_NavItem> _items = [
    _NavItem(NavSection.pacientes, 'Pacientes', '/pacientes'),
    _NavItem(NavSection.calendario, 'Calendario', '/calendario'),
    _NavItem(NavSection.pagos, 'Pagos', '/pagos'),
    _NavItem(NavSection.reportes, 'Reportes', '/reportes'),
  ];

  void _go(BuildContext context, String route) {
    Navigator.of(context).pushNamedAndRemoveUntil(route, (r) => false);
  }

  Future<void> _logout(BuildContext context) async {
    try {
      await appState.logout();
    } catch (_) {
      // Permitir salir de la interfaz aunque la API no responda.
    }
    if (context.mounted) _go(context, '/');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppColors.teal,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.cream,
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: Image.asset(
                        'assets/images/logo_consultorio.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: () => _go(context, '/inicio'),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        'Consultas terapéuticas',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 19,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _logout(context),
                    icon: const Icon(
                      Icons.logout,
                      size: 18,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'Cerrar sesión',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              color: AppColors.bar,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    PopupMenuButton<String>(
                      tooltip: 'Abrir menú de navegación',
                      onSelected: (route) => _go(context, route),
                      itemBuilder: (context) => [
                        for (final item in _items)
                          PopupMenuItem<String>(
                            value: item.route,
                            child: Text(item.label),
                          ),
                      ],
                      child: const Padding(
                        padding: EdgeInsets.only(right: 24, top: 12, bottom: 12),
                        child: Text(
                          'MENÚ  ▾',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ),
                    for (final item in _items)
                      InkWell(
                        onTap: () => _go(context, item.route),
                        child: Container(
                          margin: const EdgeInsets.only(right: 28),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: item.section == section
                                    ? AppColors.teal
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                          ),
                          child: Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.text,
                              fontWeight: item.section == section
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
