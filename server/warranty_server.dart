import 'dart:convert';
import 'dart:io';

import 'sample_warranties.dart';

/// A small REST server that keeps the warranties in a JSON file, so changes
/// are still there after the app or the server is restarted.
class WarrantyServer {
  WarrantyServer._(this._httpServer, this._dataFile, this._responseDelay);

  final HttpServer _httpServer;
  final File _dataFile;
  final Duration _responseDelay;
  List<Map<String, dynamic>> _warranties = [];

  int get port => _httpServer.port;

  static Future<WarrantyServer> start({
    required File dataFile,
    int port = 8080,
    Duration responseDelay = Duration.zero,
    bool withSampleData = false,
  }) async {
    // anyIPv4 lets the emulator, or a phone on the same Wi-Fi, connect.
    final httpServer = await HttpServer.bind(InternetAddress.anyIPv4, port);
    final server = WarrantyServer._(httpServer, dataFile, responseDelay);
    server._readDataFile(withSampleData: withSampleData);
    server._listen();
    return server;
  }

  Future<void> stop() => _httpServer.close(force: true);

  /// Requests are answered one at a time, so two changes cannot overlap.
  Future<void> _listen() async {
    await for (final request in _httpServer) {
      await _answer(request);
    }
  }

  Future<void> _answer(HttpRequest request) async {
    final response = request.response;
    // Lets the web version of the app call this server.
    response.headers
      ..set('Access-Control-Allow-Origin', '*')
      ..set('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS')
      ..set('Access-Control-Allow-Headers', 'Content-Type')
      ..contentType = ContentType.json;
    try {
      if (request.method == 'OPTIONS') {
        response.statusCode = HttpStatus.noContent;
      } else {
        await Future<void>.delayed(_responseDelay);
        await _handle(request, response);
      }
      await response.close();
    } on FormatException catch (error) {
      _writeJson(response, HttpStatus.badRequest, {'error': error.message});
      await response.close();
    } catch (error) {
      // For example, the app was closed before the answer was sent.
      stderr.writeln('Request failed: $error');
    }
  }

  Future<void> _handle(HttpRequest request, HttpResponse response) async {
    final pathSegments = request.uri.pathSegments;
    final isKnownPath =
        pathSegments.isNotEmpty &&
        pathSegments.length <= 2 &&
        pathSegments.first == 'warranties';
    if (!isKnownPath) {
      _writeNotFound(response);
    } else if (pathSegments.length == 1) {
      await _handleCollection(request, response);
    } else {
      await _handleItem(request, response, int.tryParse(pathSegments[1]));
    }
  }

  /// Handles /warranties
  Future<void> _handleCollection(
    HttpRequest request,
    HttpResponse response,
  ) async {
    switch (request.method) {
      case 'GET':
        _writeJson(response, HttpStatus.ok, _warranties);
      case 'POST':
        final newWarranty = await _readBody(request);
        newWarranty['id'] = _nextId();
        _warranties.add(newWarranty);
        _writeDataFile();
        _writeJson(response, HttpStatus.created, newWarranty);
      default:
        _writeNotAllowed(response);
    }
  }

  /// Handles /warranties/{id}
  Future<void> _handleItem(
    HttpRequest request,
    HttpResponse response,
    int? id,
  ) async {
    final position = _warranties.indexWhere((warranty) => warranty['id'] == id);
    if (position == -1) return _writeNotFound(response);

    switch (request.method) {
      case 'GET':
        _writeJson(response, HttpStatus.ok, _warranties[position]);
      case 'PUT':
        final changedWarranty = await _readBody(request);
        changedWarranty['id'] = id;
        _warranties[position] = changedWarranty;
        _writeDataFile();
        _writeJson(response, HttpStatus.ok, changedWarranty);
      case 'DELETE':
        _warranties.removeAt(position);
        _writeDataFile();
        response.statusCode = HttpStatus.noContent;
      default:
        _writeNotAllowed(response);
    }
  }

  int _nextId() {
    var highestId = 0;
    for (final warranty in _warranties) {
      final id = warranty['id'] as int;
      if (id > highestId) highestId = id;
    }
    return highestId + 1;
  }

  /// Reads the request body and rejects incomplete warranties.
  Future<Map<String, dynamic>> _readBody(HttpRequest request) async {
    final body = jsonDecode(await utf8.decoder.bind(request).join());
    if (body is! Map<String, dynamic>) {
      throw const FormatException('A JSON object is required.');
    }
    final productName = body['productName'];
    final purchaseDate = body['purchaseDate'];
    final hasRequiredFields =
        productName is String &&
        productName.trim().isNotEmpty &&
        body['brandName'] is String &&
        body['storeName'] is String &&
        purchaseDate is String &&
        DateTime.tryParse(purchaseDate) != null &&
        body['warrantyMonths'] is int &&
        body['purchasePrice'] is num;
    if (!hasRequiredFields) {
      throw const FormatException('A required field is missing or invalid.');
    }
    return body;
  }

  void _readDataFile({required bool withSampleData}) {
    if (_dataFile.existsSync()) {
      final savedList =
          jsonDecode(_dataFile.readAsStringSync()) as List<dynamic>;
      _warranties = [
        for (final savedWarranty in savedList)
          savedWarranty as Map<String, dynamic>,
      ];
      return;
    }
    _warranties = withSampleData ? createSampleWarranties(DateTime.now()) : [];
    _writeDataFile();
  }

  void _writeDataFile() {
    _dataFile.parent.createSync(recursive: true);
    _dataFile.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(_warranties),
    );
  }

  void _writeJson(HttpResponse response, int statusCode, Object body) {
    response
      ..statusCode = statusCode
      ..write(jsonEncode(body));
  }

  void _writeNotFound(HttpResponse response) {
    _writeJson(response, HttpStatus.notFound, {'error': 'Not found.'});
  }

  void _writeNotAllowed(HttpResponse response) {
    _writeJson(response, HttpStatus.methodNotAllowed, {
      'error': 'Method not allowed.',
    });
  }
}
