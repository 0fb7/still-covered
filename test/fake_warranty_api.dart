import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:still_covered/models/warranty.dart';
import 'package:still_covered/repositories/warranty_repository.dart';

/// An in-memory replacement for the server, so tests need no network.
class FakeWarrantyApi {
  FakeWarrantyApi([List<Warranty> warranties = const []])
    : savedWarranties = [for (final warranty in warranties) warranty.toJson()];

  final List<Map<String, dynamic>> savedWarranties;

  /// For example: GET /warranties.
  final List<String> requests = [];

  /// When true, every request fails as if the server was switched off.
  bool isOffline = false;

  /// While set, answers wait for this to complete.
  Completer<void>? pendingAnswer;

  late final WarrantyRepository repository = WarrantyRepository(
    baseUrl: 'http://test.server',
    httpClient: MockClient(_answer),
  );

  Future<http.Response> _answer(http.Request request) async {
    requests.add('${request.method} ${request.url.path}');
    await pendingAnswer?.future;
    if (isOffline) throw http.ClientException('Connection refused');

    final pathSegments = request.url.pathSegments;
    if (pathSegments.length == 1) {
      if (request.method == 'GET') return _json(200, savedWarranties);
      final newWarranty = jsonDecode(request.body) as Map<String, dynamic>;
      newWarranty['id'] = savedWarranties.length + 100;
      savedWarranties.add(newWarranty);
      return _json(201, newWarranty);
    }

    final id = int.parse(pathSegments[1]);
    final position = savedWarranties.indexWhere(
      (warranty) => warranty['id'] == id,
    );
    if (position == -1) return _json(404, {'error': 'Not found.'});
    switch (request.method) {
      case 'PUT':
        savedWarranties[position] =
            jsonDecode(request.body) as Map<String, dynamic>;
      case 'DELETE':
        savedWarranties.removeAt(position);
        return http.Response('', 204);
    }
    return _json(200, savedWarranties[position]);
  }

  static http.Response _json(int statusCode, Object body) {
    return http.Response(jsonEncode(body), statusCode);
  }
}

/// A warranty whose last day of cover is [daysLeft] days from today.
Warranty createWarranty({
  int? id,
  String productName = 'Cordless drill',
  int daysLeft = 400,
  double purchasePrice = 449,
}) {
  const warrantyMonths = 24;
  final today = DateTime.now();
  final expiryDate = DateTime(today.year, today.month, today.day + daysLeft);
  return Warranty(
    id: id,
    productName: productName,
    brandName: 'Bosch',
    category: ProductCategory.tools,
    storeName: 'SACO',
    purchaseDate: DateTime(
      expiryDate.year - 2,
      expiryDate.month,
      expiryDate.day,
    ),
    warrantyMonths: warrantyMonths,
    purchasePrice: purchasePrice,
    serialNumber: 'GSR-120',
    receiptNote: 'Receipt photo is in the Home album.',
  );
}
