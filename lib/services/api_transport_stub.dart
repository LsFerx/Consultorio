Future<String> sendApiRequest(
  String url, {
  required String method,
  String? body,
}) {
  throw UnsupportedError(
    'La conexión actual está preparada para Flutter Web. Ejecuta la aplicación en Chrome.',
  );
}

void openApiDocument(String url) {
  throw UnsupportedError(
    'La apertura de documentos está disponible en Flutter Web.',
  );
}

void openExternalUrl(String url) {
  throw UnsupportedError(
    'La apertura de enlaces está disponible en Flutter Web.',
  );
}
