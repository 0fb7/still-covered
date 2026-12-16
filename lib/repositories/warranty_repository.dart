import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/warranty.dart';

/// A failed request, with a message that can be shown to the user.
class RepositoryException implements Exception {
  const RepositoryException(this.message, {this.isNotFound = false});

  final String message;

  /// True when the server answered 404: the warranty no longer exists.
  final bool isNotFound;

  @override
  String toString() => message;
}

/// All communication with the warranty REST API happens here.
class WarrantyRepository {
  WarrantyRepository({required this.baseUrl, http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  static const Duration _requestTimeout = Duration(seconds: 10);
  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json; charset=utf-8',
  };
  static const String _unreadableAnswer =
      'The server sent an answer the app could not read.';

  final String baseUrl;
  final http.Client _httpClient;

  Uri get _collectionUrl => Uri.parse('$baseUrl/warranties');
  Uri _itemUrl(int id) => Uri.parse('$baseUrl/warranties/$id');

  /// GET /warranties
  Future<List<Warranty>> fetchAll() {
    return _send(
      () => _httpClient.get(_collectionUrl),
      (responseBody) => [
        for (final warrantyJson in jsonDecode(responseBody) as List<dynamic>)
          Warranty.fromJson(warrantyJson as Map<String, dynamic>),
      ],
    );
  }

  /// GET /warranties/{id}
  Future<Warranty> fetchOne(int id) {
    return _send(() => _httpClient.get(_itemUrl(id)), _parseWarranty);
  }

  /// POST /warranties. The returned copy has the id chosen by the server.
  Future<Warranty> create(Warranty newWarranty) {
    return _send(
      () => _httpClient.post(
        _collectionUrl,
        headers: _jsonHeaders,
        body: jsonEncode(newWarranty.toJson()),
      ),
      _parseWarranty,
    );
  }

  /// PUT /warranties/{id}
  Future<Warranty> update(Warranty changedWarranty) {
    return _send(
      () => _httpClient.put(
        _itemUrl(changedWarranty.id!),
        headers: _jsonHeaders,
        body: jsonEncode(changedWarranty.toJson()),
      ),
      _parseWarranty,
    );
  }

  /// DELETE /warranties/{id}
  Future<void> delete(int id) {
    return _send(() => _httpClient.delete(_itemUrl(id)), (_) {});
  }

  void close() => _httpClient.close();

  static Warranty _parseWarranty(String responseBody) {
    return Warranty.fromJson(jsonDecode(responseBody) as Map<String, dynamic>);
  }

  /// Sends a request, checks the status code and reads the body. Every kind
  /// of failure becomes a [RepositoryException] with a readable message.
  Future<ResultType> _send<ResultType>(
    Future<http.Response> Function() request,
    ResultType Function(String responseBody) readBody,
  ) async {
    try {
      final response = await request().timeout(_requestTimeout);
      if (response.statusCode == 404) {
        throw const RepositoryException(
          'This warranty no longer exists on the server.',
          isNotFound: true,
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw RepositoryException(
          'The server could not complete the request '
          '(error ${response.statusCode}).',
        );
      }
      return readBody(response.body);
    } on TimeoutException {
      throw const RepositoryException(
        'The server took too long to answer. Please try again.',
      );
    } on http.ClientException {
      throw const RepositoryException(
        'Could not reach the server. Check that it is running and that '
        'you are connected.',
      );
    } on FormatException {
      throw const RepositoryException(_unreadableAnswer);
    } on TypeError {
      // A field was missing or had the wrong type.
      throw const RepositoryException(_unreadableAnswer);
    }
  }
}
