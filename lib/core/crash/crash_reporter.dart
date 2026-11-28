import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sends errors to a crash-reporting service. Never throws.
abstract class CrashReporter {
  /// An error the app survived (for example a failed background sync).
  Future<void> recordNonFatal(Object error, StackTrace? stack, {String? reason});

  /// Tags reports with the anonymous account id. Null clears it.
  Future<void> setUserId(String? userId);

  /// Crashes the app on purpose, to check reporting works.
  void crashForTesting();
}

class FirebaseCrashReporter implements CrashReporter {
  @override
  Future<void> recordNonFatal(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async {
    try {
      await FirebaseCrashlytics.instance.recordError(
        error,
        stack,
        reason: reason,
      );
    } catch (e) {
      debugPrint('Could not report error: $e');
    }
  }

  @override
  Future<void> setUserId(String? userId) async {
    try {
      // An empty id clears it.
      await FirebaseCrashlytics.instance.setUserIdentifier(userId ?? '');
    } catch (e) {
      debugPrint('Could not set crash report user id: $e');
    }
  }

  @override
  void crashForTesting() => FirebaseCrashlytics.instance.crash();
}

final crashReporterProvider = Provider<CrashReporter>(
  (ref) => FirebaseCrashReporter(),
);