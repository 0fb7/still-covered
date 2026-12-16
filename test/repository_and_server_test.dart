import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:still_covered/repositories/warranty_repository.dart';

import '../server/warranty_server.dart';
import 'fake_warranty_api.dart';

void main() {
  group('Repository with the real server', () {
    late Directory temporaryDirectory;
    late File dataFile;
    late WarrantyServer server;
    late WarrantyRepository repository;

    Future<void> startServer({bool withSampleData = false}) async {
      server = await WarrantyServer.start(
        dataFile: dataFile,
        port: 0, // Any free port.
        withSampleData: withSampleData,
      );
      repository = WarrantyRepository(
        baseUrl: 'http://localhost:${server.port}',
      );
    }

    Future<void> stopServer() async {
      repository.close();
      await server.stop();
    }

    setUp(() {
      temporaryDirectory = Directory.systemTemp.createTempSync('warranties');
      dataFile = File('${temporaryDirectory.path}/warranties.json');
    });

    tearDown(() async {
      await stopServer();
      temporaryDirectory.deleteSync(recursive: true);
    });

    test('create, read, update and delete are saved by the server', () async {
      await startServer();
      expect(await repository.fetchAll(), isEmpty);

      final created = await repository.create(
        createWarranty(productName: 'Kettle غلاية'),
      );
      expect(created.id, 1);
      expect((await repository.fetchOne(1)).productName, 'Kettle غلاية');

      await repository.update(createWarranty(id: 1, productName: 'Toaster'));
      expect((await repository.fetchAll()).single.productName, 'Toaster');

      // A restarted server must still have the change.
      await stopServer();
      await startServer();
      expect((await repository.fetchAll()).single.productName, 'Toaster');

      await repository.delete(1);
      expect(await repository.fetchAll(), isEmpty);
    });

    test('sample data contains every coverage status', () async {
      await startServer(withSampleData: true);
      final today = DateTime.now();
      final statuses = {
        for (final warranty in await repository.fetchAll())
          warranty.statusOn(today),
      };
      expect(statuses, hasLength(3));
    });

    test('an unknown id is reported as not found', () async {
      await startServer();
      expect(
        () => repository.fetchOne(99),
        throwsA(
          isA<RepositoryException>().having(
            (error) => error.isNotFound,
            'isNotFound',
            isTrue,
          ),
        ),
      );
    });

    test('the server rejects an incomplete warranty', () async {
      await startServer();
      final response = await http.post(
        Uri.parse('http://localhost:${server.port}/warranties'),
        body: '{"productName": "Only a name"}',
      );
      expect(response.statusCode, 400);
      expect(await repository.fetchAll(), isEmpty);
    });
  });

  group('Repository errors become readable messages', () {
    Future<void> expectMessage(MockClient client, String expectedText) async {
      final repository = WarrantyRepository(
        baseUrl: 'http://test.server',
        httpClient: client,
      );
      await expectLater(
        repository.fetchAll(),
        throwsA(
          isA<RepositoryException>().having(
            (error) => error.message,
            'message',
            contains(expectedText),
          ),
        ),
      );
    }

    test('no connection', () {
      return expectMessage(
        MockClient((_) async => throw http.ClientException('refused')),
        'Could not reach the server',
      );
    });

    test('server error', () {
      return expectMessage(
        MockClient((_) async => http.Response('', 500)),
        'error 500',
      );
    });

    test('unreadable answers', () async {
      for (final body in ['<html>', '{"a": 1}', '[{"id": "text"}]']) {
        await expectMessage(
          MockClient((_) async => http.Response(body, 200)),
          'could not read',
        );
      }
    });
  });
}
