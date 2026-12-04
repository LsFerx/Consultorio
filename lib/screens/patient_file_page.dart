import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_shell.dart';
import '../widgets/common.dart';

/// Expediente del consultante = Mapa de seguimiento (formato de la clienta).
class PatientFilePage extends StatefulWidget {
  const PatientFilePage({super.key, required this.patientId});
  final String patientId;

  @override
  State<PatientFilePage> createState() => _PatientFilePageState();
}

class _PatientFilePageState extends State<PatientFilePage> {
  late final Patient? _p = appState.patientById(widget.patientId);
  final _motivo = TextEditingController();
  final _objetivos = TextEditingController();
  final _hipotesis = TextEditingController();
  final _recursos = TextEditingController();
  final _alertas = TextEditingController();
  final _notas = TextEditingController();
  final List<TextEditingController> _temaCtl = List.generate(
    3,
    (_) => TextEditingController(),
  );
  final List<bool> _temaDone = [false, false, false];

  @override
  void initState() {
    super.initState();
    _load();
    appState
        .loadPatientFile(widget.patientId)
        .then((_) {
          if (mounted) setState(_load);
        })
        .catchError((Object error) {
          if (mounted)
            showSnack(context, 'No se pudo cargar el expediente: $error');
        });
  }

  void _load() {
    final p = _p;
    if (p == null) return;
    _motivo.text = p.motivo;
    _objetivos.text = p.objetivos;
    _hipotesis.text = p.hipotesis;
    _recursos.text = p.recursos;
    _alertas.text = p.alertas;
    _notas.text = p.notas;
    for (var i = 0; i < 3; i++) {
      _temaCtl[i].text = p.temas[i].text;
      _temaDone[i] = p.temas[i].done;
    }
  }

  @override
  void dispose() {
    for (final c in [
      _motivo,
      _objetivos,
      _hipotesis,
      _recursos,
      _alertas,
      _notas,
      ..._temaCtl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final p = _p;
    if (p == null) return;
    p.motivo = _motivo.text.trim();
    p.objetivos = _objetivos.text.trim();
    p.hipotesis = _hipotesis.text.trim();
    p.recursos = _recursos.text.trim();
    p.alertas = _alertas.text.trim();
    p.notas = _notas.text.trim();
    for (var i = 0; i < 3; i++) {
      p.temas[i].text = _temaCtl[i].text.trim();
      p.temas[i].done = _temaDone[i];
    }
    try {
      await appState.updatePatientFile(p);
      if (mounted) showSnack(context, 'Cambios guardados');
    } catch (error) {
      try {
        await appState.loadPatientFile(p.id);
      } catch (_) {
        // Mantener los datos visibles para que el usuario pueda reintentarlo.
      }
      if (mounted) {
        setState(_load);
        showSnack(context, 'No se pudieron guardar los cambios: $error');
      }
    }
  }

  void _cancel() {
    setState(_load);
    showSnack(context, 'Se descartaron los cambios');
  }

  Widget _area(TextEditingController c, {int lines = 3, String? hint}) {
    return TextField(
      controller: c,
      minLines: lines,
      maxLines: lines + 3,
      decoration: inputDeco(hint),
    );
  }

  Widget _infoStrip(Patient p) {
    Widget item(String label, String value) => Padding(
      padding: const EdgeInsets.only(right: 32, top: 2, bottom: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(value),
        ],
      ),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.bar,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Wrap(
        children: [
          item('Consultante', p.nombre),
          item('Fecha', fmtDate(DateTime.now())),
          item('Sesiones registradas', '${p.sessions.length}'),
          item('Estatus', p.estatus),
        ],
      ),
    );
  }

  void _showSession(SessionRecord s) {
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.teal,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(value.isEmpty ? '—' : value),
        ],
      ),
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Sesión ${s.number} · ${fmtDate(s.date)}'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                row('MODALIDAD', s.modalidad.label),
                row('SESIÓN', s.sesion),
                row('FORMULACIÓN', s.formulacion),
                row('PALABRA CLAVE DEL PROCESO', s.palabraClave),
                row('SEGUIMIENTO', s.seguimiento),
                row(
                  'PRÓXIMA SESIÓN',
                  s.proxima == null ? '' : fmtDate(s.proxima!),
                ),
                row('NOTA PERSONAL / RECORDATORIO', s.notaPersonal),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (p == null) {
      return AppShell(
        section: NavSection.pacientes,
        child: const Text('No se encontró el expediente.'),
      );
    }
    return AppShell(
      section: NavSection.pacientes,
      child: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final sessions = [...p.sessions]
            ..sort((a, b) => a.date.compareTo(b.date));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Lista de pacientes'),
              ),
              PageHeader(
                title: 'Expediente · Mapa de seguimiento',
                trailing: Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => ApiClient.openTermsPdf(p.id),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Descargar términos'),
                    ),
                    FilledButton(
                      style: filledStyle,
                      onPressed: () =>
                          Navigator.of(context)
                              .pushNamed('/sesion/nueva', arguments: p.id),
                      child: const Text('+ Registrar sesión'),
                    ),
                  ],
                ),
              ),
              _infoStrip(p),
              const SizedBox(height: 16),
              TwoCols(
                left: SectionCard(
                  title: 'Motivo de consulta',
                  hint: '(versión breve)',
                  child: _area(_motivo, lines: 2),
                ),
                right: SectionCard(
                  title: 'Objetivo(s) del proceso',
                  child: _area(_objetivos, lines: 2),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionBar('Ruta del proceso'),
                    const SizedBox(height: 10),
                    SimpleTable(
                      headers: const [
                        'Fecha',
                        'Sesión',
                        'Tema central',
                        'Hallazgo / Formulación',
                        'Próximo paso',
                      ],
                      flex: const [2, 1, 3, 5, 4],
                      minWidth: 720,
                      emptyText: 'Aún no hay sesiones registradas. Usa «+ Registrar sesión».',
                      onRowTap: (i) => _showSession(sessions[i]),
                      rows: [
                        for (final s in sessions)
                          [
                            Text(fmtDate(s.date)),
                            Text('${s.number}'),
                            Text(s.palabraClave.isEmpty ? '—' : s.palabraClave),
                            Text(
                              s.formulacion.isEmpty ? '—' : s.formulacion,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              s.seguimiento.isEmpty ? '—' : s.seguimiento,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 6, left: 2),
                      child: Text(
                        'Toca una fila para ver la sesión completa.',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TwoCols(
                left: SectionCard(
                  title: 'Hipótesis actuales',
                  child: _area(_hipotesis, lines: 4),
                ),
                right: SectionCard(
                  title: 'Temas pendientes por explorar',
                  child: Column(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Row(
                          children: [
                            Checkbox(
                              value: _temaDone[i],
                              onChanged: (v) =>
                                  setState(() => _temaDone[i] = v ?? false),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: TextField(
                                  controller: _temaCtl[i],
                                  decoration: inputDeco('Tema ${i + 1}'),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TwoCols(
                left: SectionCard(
                  title: 'Recursos y fortalezas',
                  child: _area(_recursos, lines: 3),
                ),
                right: SectionCard(
                  title: 'Alertas / recordatorios',
                  child: _area(_alertas, lines: 3),
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(title: 'Notas', child: _area(_notas, lines: 4)),
              const SizedBox(height: 20),
              FormButtons(
                onCancel: _cancel,
                onSave: _save,
                saveLabel: 'Guardar cambios',
              ),
            ],
          );
        },
      ),
    );
  }
}
