enum Modalidad { presencial, enLinea }

extension ModalidadX on Modalidad {
  String get label => this == Modalidad.presencial ? 'Presencial' : 'En línea';
}

enum MetodoPago { efectivo, transferencia }

extension MetodoPagoX on MetodoPago {
  String get label =>
      this == MetodoPago.efectivo ? 'Efectivo' : 'Transferencia';
}

class Tema {
  String text;
  bool done;
  Tema({this.text = '', this.done = false});
}

class SessionRecord {
  final String id;
  final int number;
  final DateTime date;
  final Modalidad modalidad;
  final String sesion;
  final String formulacion;
  final String palabraClave;
  final String seguimiento;
  final DateTime? proxima;
  final String notaPersonal;

  SessionRecord({
    required this.id,
    required this.number,
    required this.date,
    required this.modalidad,
    this.sesion = '',
    this.formulacion = '',
    this.palabraClave = '',
    this.seguimiento = '',
    this.proxima,
    this.notaPersonal = '',
  });
}

class Patient {
  final String id;
  String nombre;
  String contacto;
  String? telefono;
  String? correo;
  String estatus;
  int? estadoId;
  bool termsDelivered;
  bool termsAccepted;

  // Mapa de seguimiento (expediente)
  String motivo = '';
  String objetivos = '';
  String hipotesis = '';
  String recursos = '';
  String alertas = '';
  String notas = '';
  List<Tema> temas = [Tema(), Tema(), Tema()];
  final List<SessionRecord> sessions = [];

  Patient({
    required this.id,
    required this.nombre,
    this.contacto = '',
    this.telefono,
    this.correo,
    this.estatus = 'Activo',
    this.estadoId,
    this.termsDelivered = false,
    this.termsAccepted = false,
  });
}

class Appointment {
  final String id;
  final String patientId;
  final DateTime start;
  final Modalidad modalidad;
  final String meetLink;

  Appointment({
    required this.id,
    required this.patientId,
    required this.start,
    required this.modalidad,
    this.meetLink = '',
  });
}

class Payment {
  final String id;
  final String patientId;
  final DateTime date;
  final double amount;
  final MetodoPago metodo;
  final String estado;

  Payment({
    required this.id,
    required this.patientId,
    required this.date,
    required this.amount,
    required this.metodo,
    this.estado = 'pagado',
  });
}

class Expense {
  final String id;
  final String concepto;
  final DateTime date;
  final double amount;
  final String categoria;
  final String observaciones;

  Expense({
    required this.id,
    required this.concepto,
    required this.date,
    required this.amount,
    required this.categoria,
    this.observaciones = '',
  });
}
