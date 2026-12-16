import 'dart:io';

import 'warranty_server.dart';

const String defaultFilePath = 'server/data/warranties.json';

/// Starts the warranty server. Run it from the project folder:
///   dart run server/server.dart
///
/// Options:
///   --delay=3000        wait before each answer, to see the loading state
///   --file=path.json    use another data file (a new one starts empty)
Future<void> main(List<String> arguments) async {
  var dataFilePath = defaultFilePath;
  var delayMilliseconds = 0;
  for (final argument in arguments) {
    if (argument.startsWith('--file=')) {
      dataFilePath = argument.substring('--file='.length);
    } else if (argument.startsWith('--delay=')) {
      delayMilliseconds = int.parse(argument.substring('--delay='.length));
    } else {
      stderr.writeln('Unknown option: $argument');
      exit(1);
    }
  }

  final server = await WarrantyServer.start(
    dataFile: File(dataFilePath),
    responseDelay: Duration(milliseconds: delayMilliseconds),
    withSampleData: dataFilePath == defaultFilePath,
  );
  stdout.writeln('Server running: http://localhost:${server.port}/warranties');
  stdout.writeln('Data file: $dataFilePath');
  stdout.writeln('Press Ctrl+C to stop.');
}
