import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_shell.dart';
import '../widgets/common.dart';

/// Registro de sesión (formato de la clienta).
class SessionFormPage extends StatefulWidget {
  const SessionFormPage({super.key, required this.patientId});
  final String patientId;

  @override
  State<SessionFormPage> createState() => _SessionFormPageState();
}

class _SessionFormPageState extends State<SessionFormPage> {
  late final Patient? _p = appState.patientById(widget.patientId);
  DateTime _fecha = dateOnly(DateTime.now());
  late final TextEditingController _numero = TextEditingController(
    text: '${appState.nextSessionNumber(widget.patientId)}',
  );
  Modalidad _mod = Modalidad.presencial;
  final _sesion = TextEditingController();
  final _formulacion = TextEditingController();
  final _palabra = TextEditingController();
  final _seguimiento = TextEditingController();
  final _nota = TextEditingController();
  DateTime? _proxima;
  bool _agendar = false;
  TimeOfDay _hora = const TimeOfDay(hour: 10, minute: 0);

  @override
  void dispose() {
    for (final c in [
      _numero,
      _sesion,
      _formulacion,
      _palabra,
      _seguimiento,
      _nota,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final p = _p;
    if (p == null) return;
    final n = int.tryParse(_numero.text.trim());
    if (n == null || n < 1) {
      showSnack(context, 'Escribe un número de sesión válido');
      return;
    }
    try {
      await appState.addSession(
        p.id,
        SessionRecord(
          id: appState.newId(),
          number: n,
          date: _fecha,
          modalidad: _mod,
          sesion: _sesion.text.trim(),
          formulacion: _formulacion.text.trim(),
          palabraClave: _palabra.text.trim(),
          seguimiento: _seguimiento.text.trim(),
          proxima: _proxima,
          notaPersonal: _nota.text.trim(),
        ),
      );
      var scheduleWarning = false;
      if (_agendar && _proxima != null) {
        try {
          await appState.addAppointment(
            Appointment(
              id: '',
              patientId: p.id,
              start: DateTime(
                _proxima!.year,
                _proxima!.month,
                _proxima!.day,
                _hora.hour,
                _hora.minute,
              ),
              modalidad: _mod,
            ),
          );
        } catch (_) {
          scheduleWarning = true;
        }
      }
      if (mounted) {
        showSnack(
          context,
          scheduleWarning
              ? 'Sesión guardada; no se pudo agendar la siguiente.'
              : 'Sesión guardada en la ruta del proceso',
        );
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) showSnack(context, 'No se pudo guardar la sesión: $error');
    }
  }

  Widget _text(TextEditingController c, {int lines = 4, String? hint}) {
    return TextField(
      controller: c,
      minLines: lines,
      maxLines: lines + 4,
      decoration: inputDeco(hint),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (p == null) {
      return AppShell(
        section: NavSection.pacientes,
        child: const Text('No se encontró el consultante.'),
      );
    }
    return AppShell(
      section: NavSection.pacientes,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Expediente'),
          ),
          const PageHeader(
            title: 'Registro de sesión',
            subtitle: 'Campos del formato de registro de la clienta',
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.bar,
              borderRadius: BorderRadius.circular(14),
            ),
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth > 760;
                final consultante = LabeledField(
                  label: 'Consultante',
                  child: InputDecorator(
                    decoration: inputDeco(),
                    child: Text(p.nombre),
                  ),
                );
                final fecha = LabeledField(
                  label: 'Fecha',
                  child: DateField(
                    value: _fecha,
                    onChanged: (d) => setState(() => _fecha = d ?? _fecha),
                  ),
                );
                final sesion = LabeledField(
                  label: 'Sesión (número)',
                  child: TextField(
                    controller: _numero,
                    keyboardType: TextInputType.number,
                    decoration: inputDeco(),
                  ),
                );
                if (!wide) {
                  return Column(children: [consultante, fecha, sesion]);
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: consultante),
                    const SizedBox(width: 14),
                    Expanded(flex: 3, child: fecha),
                    const SizedBox(width: 14),
                    Expanded(flex: 2, child: sesion),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Modalidad',
            child: SegmentedButton<Modalidad>(
              segments: const <ButtonSegment<Modalidad>>[
                ButtonSegment<Modalidad>(
                  value: Modalidad.presencial,
                  label: Text('Presencial'),
                ),
                ButtonSegment<Modalidad>(
                  value: Modalidad.enLinea,
                  label: Text('En línea'),
                ),
              ],
              selected: {_mod},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _mod = s.first),
            ),
          ),
          SectionCard(
            title: 'Sesión',
            hint: 'Lo trabajado, eventos relevantes, frases clave, emociones, situaciones, cambios.',
            child: _text(_sesion, lines: 5),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Formulación',
            hint: 'Hipótesis, patrones, recursos, factores mantenedores, conexiones, preguntas clínicas.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _text(_formulacion, lines: 4),
                const SizedBox(height: 12),
                const Text(
                  'PALABRA CLAVE DEL PROCESO',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.teal,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(controller: _palabra, decoration: inputDeco()),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Seguimiento',
            hint: 'Acuerdos, tareas, temas a retomar, objetivos para la próxima sesión.',
            child: _text(_seguimiento, lines: 4),
          ),
          const SizedBox(height: 16),
          TwoCols(
            left: Panel(
              title: 'Próxima sesión',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DateField(
                    value: _proxima,
                    clearable: true,
                    onChanged: (d) => setState(() {
                      _proxima = d;
                      if (d == null) _agendar = false;
                    }),
                  ),
                  if (_proxima != null) ...[
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _agendar,
                      onChanged: (v) => setState(() => _agendar = v ?? false),
                      title: const Text('Agendar en el calendario'),
                    ),
                    if (_agendar) ...[
                      TimeField(
                        value: _hora,
                        onChanged: (t) => setState(() => _hora = t),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => ApiClient.openGoogleCalendarEvent(
                          DateTime(
                            _proxima!.year,
                            _proxima!.month,
                            _proxima!.day,
                            _hora.hour,
                            _hora.minute,
                          ),
                        ),
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Preparar evento en Google Calendar'),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            right: Panel(
              title: 'Nota personal / recordatorio',
              child: _text(_nota, lines: 3),
            ),
          ),
          const SizedBox(height: 20),
          FormButtons(
            onCancel: () => Navigator.of(context).pop(),
            onSave: _save,
            saveLabel: 'Guardar sesión',
          ),
        ],
      ),
    );
  }
}
