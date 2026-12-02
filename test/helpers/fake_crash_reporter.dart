import 'package:spendly_android/core/crash/crash_reporter.dart';

class FakeCrashReporter implements CrashReporter {
  final errors = <({Object error, String? reason})>[];
  final userIds = <String?>[];
  int crashes = 0;

  @override
  Future<void> recordNonFatal(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async {
    errors.add((error: error, reason: reason));
  }

  @override
  Future<void> setUserId(String? userId) async => userIds.add(userId);

  @override
  void crashForTesting() => crashes++;
}