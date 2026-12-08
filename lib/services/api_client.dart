import 'dart:convert';

import 'api_transport_stub.dart'
    if (dart.library.html) 'api_transport_web.dart'
    as transport;

const _apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: '/api',
);

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class ApiClient {
  static String get _baseUrl => _apiBaseUrl.replaceFirst(RegExp(r'/$'), '');

  static Future<Map<String, dynamic>> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    final responseText = await transport.sendApiRequest(
      '$_baseUrl$path',
      method: method,
      body: body == null ? null : jsonEncode(body),
    );

    dynamic decoded;
    try {
      decoded = jsonDecode(responseText);
    } on FormatException {
      throw const ApiException('El servidor devolvió una respuesta no válida.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('El servidor devolvió una respuesta no válida.');
    }
    if (decoded.containsKey('error')) {
      final error = decoded['error'];
      throw ApiException(
        error is Map<String, dynamic>
            ? (error['mensaje']?.toString() ??
                  'La solicitud no pudo completarse.')
            : 'La solicitud no pudo completarse.',
      );
    }
    return decoded;
  }

  static Future<Map<String, dynamic>> get(String path) => request(path);

  static Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) => request(path, method: 'POST', body: body);

  static Future<Map<String, dynamic>> put(
    String path,
    Map<String, dynamic> body,
  ) => request(path, method: 'PUT', body: body);

  static Future<Map<String, dynamic>> patch(
    String path,
    Map<String, dynamic> body,
  ) => request(path, method: 'PATCH', body: body);

  static Future<Map<String, dynamic>> delete(String path) =>
      request(path, method: 'DELETE');

  static Future<void> login(String correo, String contrasena) async {
    final data = await request(
      '/auth/login',
      method: 'POST',
      body: {'correo': correo.trim(), 'contrasena': contrasena},
    );
    if (data['usuario'] is! Map<String, dynamic>) {
      throw const ApiException('La API no confirmó el inicio de sesión.');
    }
  }

  static void openGoogleCalendarEvent(DateTime start, {int durationMinutes = 50}) {
    final end = start.add(Duration(minutes: durationMinutes));
    String googleDate(DateTime date) =>
        '${date.toUtc().year.toString().padLeft(4, '0')}'
        '${date.toUtc().month.toString().padLeft(2, '0')}'
        '${date.toUtc().day.toString().padLeft(2, '0')}T'
        '${date.toUtc().hour.toString().padLeft(2, '0')}'
        '${date.toUtc().minute.toString().padLeft(2, '0')}'
        '${date.toUtc().second.toString().padLeft(2, '0')}Z';
    final uri = Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': 'Consulta terapéutica',
      'dates': '${googleDate(start)}/${googleDate(end)}',
      'details': 'Sesión programada desde Consultorio.',
    });
    transport.openExternalUrl(uri.toString());
  }

  static void openTermsPdf(String patientId) {
    transport.openApiDocument(
      '$_baseUrl/consultantes/$patientId/terminos?descargar=1',
    );
  }
}
