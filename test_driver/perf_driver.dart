import 'package:integration_test/integration_test_driver.dart';

// Writes each watchPerformance() report to build/<reportKey>.json.
Future<void> main() => integrationDriver(
  responseDataCallback: (Map<String, dynamic>? data) async {
    if (data == null) return;
    for (final MapEntry<String, dynamic> entry in data.entries) {
      await writeResponseData(entry.value as Map<String, dynamic>, testOutputFilename: entry.key);
    }
  },
);
