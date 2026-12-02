import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/crash/crash_reporter.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/application/auth_provider.dart';
import 'features/auth/presentation/auth_gate.dart';
import 'features/lock/presentation/app_lock_gate.dart';

class SpendlyApp extends ConsumerWidget {
  const SpendlyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Tag crash reports with the anonymous account id, never the email.
    ref.listen(currentUserIdProvider, (_, userId) {
      ref.read(crashReporterProvider).setUserId(userId);
    });

    return MaterialApp(
      title: 'Spendly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const AuthGate(),
      builder: (context, child) =>
          AppLockGate(child: child ?? const SizedBox.shrink()),
    );
  }
}
