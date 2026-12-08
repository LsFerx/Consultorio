import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_shell.dart';
import '../widgets/common.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  static const List<int> _hours = [9, 10, 11, 12, 13, 14, 15, 16, 17];
  static const int _days = 6; // Lunes a sábado

  DateTime _week = weekStart(DateTime.now());

  // Formulario «Nueva sesión»
  String? _patientId;
  DateTime _date = dateOnly(DateTime.now());
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  Modalidad _mod = Modalidad.presencial;
  final _meet = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadWeek();
  }

  @override
  void dispose() {
    _meet.dispose();
    super.dispose();
  }

  Future<void> _loadWeek() async {
    final requestedEnd = DateTime(_week.year, _week.month, _week.day + 6);
    final end = requestedEnd.isAfter(maxSupportedDate)
        ? maxSupportedDate
        : requestedEnd;
    try {
      await appState.loadCalendar(_week, end);
    } catch (error) {
      if (mounted) showSnack(context, 'No se pudo cargar la agenda: $error');
    }
  }

  void _shiftWeek(int weeks) {
    final requested = DateTime(_week.year, _week.month, _week.day + 7 * weeks);
    final minimumWeek = weekStart(minSupportedDate);
    final maximumWeek = weekStart(maxSupportedDate);
    setState(() {
      _week = requested.isBefore(minimumWeek)
          ? minSupportedDate
          : requested.isAfter(maximumWeek)
              ? maximumWeek
              : requested;
    });
    _loadWeek();
  }

  void _clearForm() {
    setState(() {
      _patientId = null;
      _date = dateOnly(DateTime.now());
      _time = const TimeOfDay(hour: 9, minute: 0);
      _mod = Modalidad.presencial;
      _meet.clear();
    });
  }

  Future<void> _save() async {
    if (_patientId == null) {
      showSnack(context, 'Selecciona un consultante');
      return;
    }
    try {
      await appState.addAppointment(
        Appointment(
          id: '',
          patientId: _patientId!,
          start: DateTime(
            _date.year,
            _date.month,
            _date.day,
            _time.hour,
            _time.minute,
          ),
          modalidad: _mod,
          meetLink: _meet.text.trim(),
        ),
      );
      if (!mounted) return;
      setState(() => _week = weekStart(_date));
      _clearForm();
      await _loadWeek();
      if (mounted) showSnack(context, 'Sesión agendada');
    } catch (error) {
      if (mounted) showSnack(context, 'No se pudo agendar: $error');
    }
  }

  void _showAppointment(Appointment a) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(appState.patientName(a.patientId)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${fmtDate(a.start)} · ${fmtTime(TimeOfDay.fromDateTime(a.start))}',
            ),
            const SizedBox(height: 6),
            Text('Modalidad: ${a.modalidad.label}'),
            if (a.meetLink.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Enlace de Meet: ${a.meetLink}'),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await appState.removeAppointment(a.id);
              } catch (error) {
                if (mounted) showSnack(context, 'No se pudo cancelar: $error');
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text(
              'Eliminar',
              style: TextStyle(color: AppColors.red),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _calendar() {
    final days = [
      for (var i = 0; i < _days; i++)
        DateTime(_week.year, _week.month, _week.day + i),
    ];
    final last = days.last;
    return Panel(
      title: 'Semana del ${fmtShortDate(_week)} al ${fmtShortDate(last)}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () => _shiftWeek(-1),
            icon: const Icon(Icons.chevron_left),
          ),
          TextButton(
            onPressed: () {
              setState(() => _week = weekStart(DateTime.now()));
              _loadWeek();
            },
            child: const Text('Hoy'),
          ),
          IconButton(
            onPressed: () => _shiftWeek(1),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final minW = 640.0;
          final w = c.maxWidth < minW ? minW : c.maxWidth;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: w,
              child: ListenableBuilder(
                listenable: appState,
                builder: (context, _) => Column(
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 54),
                        for (final d in days)
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: sameDay(d, DateTime.now())
                                    ? AppColors.tealSoft
                                    : AppColors.bar,
                                border: Border.all(
                                  color: AppColors.line,
                                  width: 0.5,
                                ),
                              ),
                              child: Text(
                                '${weekdayShort[d.weekday - 1]} ${d.day}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    for (final h in _hours)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: 54,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  top: 8,
                                  right: 8,
                                ),
                                child: Text(
                                  '${two(h)}:00',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ),
                            for (final d in days)
                              Expanded(
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: 54,
                                  ),
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: AppColors.line,
                                      width: 0.5,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      for (final a
                                          in appState.appointments.where(
                                            (a) =>
                                                sameDay(a.start, d) &&
                                                a.start.hour == h,
                                          ))
                                        _chip(a),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _chip(Appointment a) {
    final online = a.modalidad == Modalidad.enLinea;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () => _showAppointment(a),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          decoration: BoxDecoration(
            color: online ? AppColors.tealSoft : AppColors.bar,
            borderRadius: BorderRadius.circular(4),
            border: Border(
              left: BorderSide(
                color: online ? AppColors.teal : AppColors.muted,
                width: 3,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appState.patientName(a.patientId),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                ),
              ),
              Text(
                '${fmtTime(TimeOfDay.fromDateTime(a.start))} · ${a.modalidad.label}',
                style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _form() {
    return Panel(
      title: 'Nueva sesión',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LabeledField(
            label: 'Consultante',
            child: DropdownButtonFormField<String>(
              initialValue: _patientId,
              decoration: inputDeco('Seleccionar consultante'),
              items: [
                for (final p in appState.patients)
                  DropdownMenuItem(value: p.id, child: Text(p.nombre)),
              ],
              onChanged: (v) => setState(() => _patientId = v),
            ),
          ),
          LabeledField(
            label: 'Fecha',
            child: DateField(
              value: _date,
              onChanged: (d) => setState(() => _date = d ?? _date),
            ),
          ),
          LabeledField(
            label: 'Hora',
            child: TimeField(
              value: _time,
              onChanged: (t) => setState(() => _time = t),
            ),
          ),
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
          LabeledField(
            label: 'Enlace de Meet (opcional)',
            child: TextField(
              controller: _meet,
              decoration: inputDeco('https://meet.google.com/...'),
            ),
          ),
          FormButtons(onCancel: _clearForm, onSave: _save),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      section: NavSection.calendario,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(title: 'Calendario de sesiones'),
          LayoutBuilder(
            builder: (context, c) {
              if (c.maxWidth >= 980) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _calendar()),
                    const SizedBox(width: 16),
                    SizedBox(
                      width: 340,
                      child: ListenableBuilder(
                        listenable: appState,
                        builder: (context, _) => _form(),
                      ),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  _calendar(),
                  const SizedBox(height: 16),
                  ListenableBuilder(
                    listenable: appState,
                    builder: (context, _) => _form(),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
