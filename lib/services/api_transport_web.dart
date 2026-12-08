import 'dart:async';
import 'dart:html' as html;

Future<String> sendApiRequest(
  String url, {
  required String method,
  String? body,
}) async {
  final request = html.HttpRequest();
  request.open(method, url);
  request.withCredentials = true;
  request.setRequestHeader('Accept', 'application/json');
  if (body != null) {
    request.setRequestHeader('Content-Type', 'application/json');
  }

  final completer = Completer<String>();
  request.onLoad.listen((_) => completer.complete(request.responseText ?? ''));
  request.onError.listen(
    (_) => completer.completeError(
      const ApiTransportException('No hubo respuesta del servidor.'),
    ),
  );
  request.send(body);
  return completer.future;
}

void openApiDocument(String url) {
  html.window.open(url, '_blank');
}

void openExternalUrl(String url) {
  html.window.open(url, '_blank', 'noopener,noreferrer');
}

class ApiTransportException implements Exception {
  const ApiTransportException(this.message);
  final String message;
}
