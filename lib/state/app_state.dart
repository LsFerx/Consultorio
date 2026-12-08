import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../utils/format.dart';

/// Estado de presentación respaldado por la API Flask.
class AppState extends ChangeNotifier {
  int _localCounter = 0;
  final List<Patient> patients = [];
  final List<Appointment> appointments = [];
  final List<Payment> payments = [];
  final List<Expense> expenses = [];
  final Map<String, int> expenseCategoryIds = {};

  bool loading = false;
  String? error;

  Patient? patientById(String id) {
    for (final patient in patients) {
      if (patient.id == id) return patient;
    }
    return null;
  }

  String patientName(String id) => patientById(id)?.nombre ?? 'Consultante';

  String newId() => 'local-${_localCounter++}';

  int nextSessionNumber(String patientId) =>
      (patientById(patientId)?.sessions.length ?? 0) + 1;

  Future<void> loadDashboardData() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await Future.wait([
        loadPatients(notify: false),
        loadCalendar(
          weekStart(DateTime.now()),
          DateTime(
            weekStart(DateTime.now()).year,
            weekStart(DateTime.now()).month,
            weekStart(DateTime.now()).day + 6,
          ),
          notify: false,
        ),
        loadPayments(notify: false),
        loadExpenses(notify: false),
      ]);
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> loadPatients({bool notify = true}) async {
    final items = await _getAll('/consultantes');
    patients
      ..clear()
      ..addAll(items.map(_patientFromJson));
    if (notify) notifyListeners();
  }

  Future<Patient> addPatient({
    required String nombre,
    required String contacto,
    required String estatus,
    required bool terms,
    bool termsAccepted = false,
  }) async {
    final trimmed = contacto.trim();
    final isEmail = trimmed.contains('@');
    final payload = <String, dynamic>{
      'nombre_completo': nombre.trim(),
      if (trimmed.isNotEmpty)
        if (isEmail) 'correo': trimmed else 'telefono': trimmed,
    };
    if (estatus != 'Activo') {
      final estados = await ApiClient.get('/estados-consultante');
      final wanted = estatus == 'Concluido' ? 'Alta' : estatus;
      final matches = _mapList(estados['items']);
      final state = matches.cast<Map<String, dynamic>?>().firstWhere(
        (item) => item?['nombre'] == wanted,
        orElse: () => null,
      );
      if (state != null) payload['estado_id'] = state['id'];
    }
    final response = await ApiClient.post('/consultantes', payload);
    final patient = _patientFromJson(
      response['consultante'] as Map<String, dynamic>,
    );
    patients.add(patient);
    if (terms || termsAccepted) {
      try {
        await ApiClient.post(
          '/consultantes/${patient.id}/terminos/aceptacion',
          {
            'terminos_enviados': true,
            'terminos_aceptados': termsAccepted,
          },
        );
        patient.termsDelivered = true;
        patient.termsAccepted = termsAccepted;
      } catch (_) {
        // El alta ya se guardó; deja constancia de que el estado de términos
        // no se confirmó para evitar duplicar al consultante si se reintenta.
      }
    }
    notifyListeners();
    return patient;
  }

  Future<void> loadPatientFile(String patientId) async {
    final patient = patientById(patientId);
    if (patient == null) return;
    final id = Uri.encodeComponent(patientId);
    final response = await ApiClient.get('/consultantes/$id/expediente');
    final sessions = await _getAll('/consultantes/$id/sesiones');
    final expediente = response['expediente'] as Map<String, dynamic>? ?? {};
    patient.motivo = (expediente['motivo_consulta'] ?? '').toString();
    patient.termsDelivered = expediente['terminos_enviados'] == true;
    patient.termsAccepted = expediente['terminos_aceptados'] == true;
    final antecedentes = (expediente['antecedentes'] ?? '').toString();
    final extra = _jsonMap(antecedentes);
    if (extra == null) {
      patient.objetivos = '';
      patient.hipotesis = '';
      patient.recursos = '';
      patient.alertas = '';
      patient.notas = antecedentes;
      patient.temas = [Tema(), Tema(), Tema()];
    } else {
      patient.objetivos = (extra['objetivos'] ?? '').toString();
      patient.hipotesis = (extra['hipotesis'] ?? '').toString();
      patient.recursos = (extra['recursos'] ?? '').toString();
      patient.alertas = (extra['alertas'] ?? '').toString();
      patient.notas = (extra['notas'] ?? '').toString();
      final temas = extra['temas'];
      patient.temas = [
        for (var i = 0; i < 3; i++)
          if (temas is List && i < temas.length && temas[i] is Map)
            Tema(
              text: (temas[i]['text'] ?? '').toString(),
              done: temas[i]['done'] == true,
            )
          else
            Tema(),
      ];
    }
    patient.sessions
      ..clear()
      ..addAll([
        for (var i = 0; i < sessions.length; i++)
          _sessionFromJson(sessions[i], i + 1),
      ]);
    notifyListeners();
  }

  Future<void> updatePatientFile(Patient patient) async {
    final antecedentes = jsonEncode({
      'objetivos': patient.objetivos,
      'hipotesis': patient.hipotesis,
      'recursos': patient.recursos,
      'alertas': patient.alertas,
      'notas': patient.notas,
      'temas': [
        for (final tema in patient.temas)
          {'text': tema.text, 'done': tema.done},
      ],
    });
    await ApiClient.put('/consultantes/${patient.id}/expediente', {
      'motivo_consulta': patient.motivo,
      'antecedentes': antecedentes,
    });
    notifyListeners();
  }

  Future<void> addSession(String patientId, SessionRecord session) async {
    final start = DateTime(
      session.date.year,
      session.date.month,
      session.date.day,
      10,
    );
    final mapa = jsonEncode({
      'numero': session.number,
      'sesion': session.sesion,
      'formulacion': session.formulacion,
      'palabra_clave': session.palabraClave,
      'seguimiento': session.seguimiento,
      'proxima': session.proxima?.toIso8601String(),
    });
    final response = await ApiClient.post('/sesiones', {
      'consultante_id': int.parse(patientId),
      'fecha_hora_inicio': _dateTimeForApi(start),
      'duracion_minutos': 50,
      'estado_sesion': 'realizada',
      'modalidad': _modalidadForApi(session.modalidad),
      'notas_sesion': session.notaPersonal,
      'mapa_seguimiento': mapa,
    });
    final created = response['sesion'] as Map<String, dynamic>;
    final patient = patientById(patientId);
    if (patient != null) {
      patient.sessions.add(
        _sessionFromJson(created, patient.sessions.length + 1),
      );
    }
    notifyListeners();
  }

  Future<void> addAppointment(Appointment appointment) async {
    final start = appointment.start;
    final response = await ApiClient.post('/sesiones', {
      'consultante_id': int.parse(appointment.patientId),
      'fecha_hora_inicio': _dateTimeForApi(start),
      'duracion_minutos': 50,
      'modalidad': _modalidadForApi(appointment.modalidad),
      if (appointment.meetLink.isNotEmpty) 'enlace_meet': appointment.meetLink,
    });
    final saved = _appointmentFromJson(
      response['sesion'] as Map<String, dynamic>,
    );
    appointments.add(saved);
    notifyListeners();
  }

  Future<void> removeAppointment(String id) async {
    await ApiClient.patch('/sesiones/$id/estado', {
      'estado_sesion': 'cancelada',
    });
    appointments.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  Future<void> loadCalendar(
    DateTime from,
    DateTime to, {
    bool notify = true,
  }) async {
    final data = await ApiClient.get(
      '/sesiones?desde=${_dateForApi(from)}&hasta=${_dateForApi(to)}',
    );
    appointments
      ..clear()
      ..addAll(
        _mapList(data['items'])
            .where(
              (item) =>
                  item['estado_sesion'] == 'programada' ||
                  item['estado_sesion'] == 'realizada',
            )
            .map(_appointmentFromJson),
      );
    if (notify) notifyListeners();
  }

  Future<void> loadPayments({bool notify = true}) async {
    final items = await _getAll('/pagos');
    payments
      ..clear()
      ..addAll(items.map(_paymentFromJson));
    if (notify) notifyListeners();
  }

  Future<void> addPayment(Payment payment) async {
    await ApiClient.post('/pagos', {
      'consultante_id': int.parse(payment.patientId),
      'monto': payment.amount,
      'fecha_pago': _dateForApi(payment.date),
      'metodo_pago': _methodForApi(payment.metodo),
      'estado_pago': 'pagado',
    });
    payments.add(payment);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await ApiClient.post('/auth/logout', {});
    } finally {
      patients.clear();
      appointments.clear();
      payments.clear();
      expenses.clear();
      expenseCategoryIds.clear();
      notifyListeners();
    }
  }

  Future<void> loadExpenses({bool notify = true}) async {
    final categories = await ApiClient.get(
      '/categorias-movimiento?tipo=egreso',
    );
    expenseCategoryIds
      ..clear()
      ..addEntries(
        _mapList(
          categories['items'],
        ).map((item) => MapEntry(item['nombre'].toString(), item['id'] as int)),
      );
    final items = await _getAll('/movimientos?tipo=egreso');
    expenses
      ..clear()
      ..addAll(items.map(_expenseFromJson));
    if (notify) notifyListeners();
  }

  Future<void> addExpense(Expense expense) async {
    var categoryId = expenseCategoryIds[expense.categoria];
    if (categoryId == null) {
      final response = await ApiClient.post('/categorias-movimiento', {
        'tipo': 'egreso',
        'nombre': expense.categoria,
      });
      categoryId = (response['categoria'] as Map<String, dynamic>)['id'] as int;
      expenseCategoryIds[expense.categoria] = categoryId;
    }
    await ApiClient.post('/movimientos', {
      'tipo': 'egreso',
      'categoria_id': categoryId,
      'monto': expense.amount,
      'fecha_movimiento': _dateForApi(expense.date),
      'descripcion': [
        expense.concepto,
        expense.observaciones,
      ].where((value) => value.isNotEmpty).join(' · '),
    });
    expenses.add(expense);
    notifyListeners();
  }

  void updatePatient() => notifyListeners();

  Future<List<Map<String, dynamic>>> _getAll(String path) async {
    final items = <Map<String, dynamic>>[];
    var page = 1;
    var pages = 1;
    do {
      final separator = path.contains('?') ? '&' : '?';
      final data = await ApiClient.get(
        '$path${separator}page=$page&per_page=100',
      );
      items.addAll(_mapList(data['items']));
      pages = (data['pages'] as num?)?.toInt() ?? 1;
      page++;
    } while (page <= pages);
    return items;
  }

  static List<Map<String, dynamic>> _mapList(dynamic value) =>
      value is List ? value.whereType<Map<String, dynamic>>().toList() : [];

  static Map<String, dynamic>? _jsonMap(String value) {
    if (value.isEmpty) return null;
    try {
      final parsed = jsonDecode(value);
      return parsed is Map<String, dynamic> ? parsed : null;
    } on FormatException {
      return null;
    }
  }

  static Patient _patientFromJson(Map<String, dynamic> data) {
    final state = data['estado'];
    final name = state is Map<String, dynamic>
        ? (state['nombre'] ?? 'Activo').toString()
        : 'Activo';
    final id = data['id'].toString();
    final patient = Patient(
      id: id,
      nombre: (data['nombre_completo'] ?? '').toString(),
      contacto: (data['telefono'] ?? data['correo'] ?? '').toString(),
      telefono: data['telefono']?.toString(),
      correo: data['correo']?.toString(),
      estatus: name == 'Alta' ? 'Concluido' : name,
      estadoId: (state is Map<String, dynamic> ? state['id'] as num? : null)
          ?.toInt(),
    );
    return patient;
  }

  static SessionRecord _sessionFromJson(Map<String, dynamic> data, int number) {
    final mapaText = (data['mapa_seguimiento'] ?? '').toString();
    final mapa = _jsonMap(mapaText) ?? {};
    return SessionRecord(
      id: data['id'].toString(),
      number: (mapa['numero'] as num?)?.toInt() ?? number,
      date: DateTime.parse(data['fecha_hora_inicio'].toString()),
      modalidad: _modalidadFromApi(data['modalidad']?.toString()),
      sesion: (mapa['sesion'] ?? '').toString(),
      formulacion: (mapa['formulacion'] ?? '').toString(),
      palabraClave: (mapa['palabra_clave'] ?? '').toString(),
      seguimiento: (mapa['seguimiento'] ?? '').toString(),
      proxima: mapa['proxima'] == null
          ? null
          : DateTime.tryParse(mapa['proxima'].toString()),
      notaPersonal: (data['notas_sesion'] ?? '').toString(),
    );
  }

  static Appointment _appointmentFromJson(Map<String, dynamic> data) {
    final consultante = data['consultante'];
    return Appointment(
      id: data['id'].toString(),
      patientId: (consultante is Map<String, dynamic> ? consultante['id'] : '')
          .toString(),
      start: DateTime.parse(data['fecha_hora_inicio'].toString()),
      modalidad: _modalidadFromApi(data['modalidad']?.toString()),
      meetLink: (data['enlace_meet'] ?? '').toString(),
    );
  }

  static Payment _paymentFromJson(Map<String, dynamic> data) {
    final consultante = data['consultante'];
    return Payment(
      id: data['id'].toString(),
      patientId: (consultante is Map<String, dynamic> ? consultante['id'] : '')
          .toString(),
      date: DateTime.parse(data['fecha_pago'].toString()),
      amount: (data['monto'] as num).toDouble(),
      metodo: data['metodo_pago'] == 'transferencia'
          ? MetodoPago.transferencia
          : MetodoPago.efectivo,
      estado: (data['estado_pago'] ?? 'pagado').toString(),
    );
  }

  static Expense _expenseFromJson(Map<String, dynamic> data) {
    final category = data['categoria'];
    final description = (data['descripcion'] ?? '').toString();
    final pieces = description.split(' · ');
    return Expense(
      id: data['id'].toString(),
      concepto: pieces.first,
      observaciones: pieces.length > 1 ? pieces.skip(1).join(' · ') : '',
      date: DateTime.parse(data['fecha_movimiento'].toString()),
      amount: (data['monto'] as num).toDouble(),
      categoria: category is Map<String, dynamic>
          ? (category['nombre'] ?? '').toString()
          : '',
    );
  }

  static Modalidad _modalidadFromApi(String? value) =>
      value == 'en_linea' ? Modalidad.enLinea : Modalidad.presencial;

  static String _modalidadForApi(Modalidad value) =>
      value == Modalidad.enLinea ? 'en_linea' : 'presencial';

  static String _methodForApi(MetodoPago value) =>
      value == MetodoPago.transferencia ? 'transferencia' : 'efectivo';

  static String _dateForApi(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static String _dateTimeForApi(DateTime date) =>
      '${_dateForApi(date)}T${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

final AppState appState = AppState();
