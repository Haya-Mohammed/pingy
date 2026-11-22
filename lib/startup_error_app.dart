import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'تعذّر تشغيل التطبيق. حاول إعادة فتحه.',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'The app could not start. Please reopen it.',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                  ),
                  if (kDebugMode) ...[
                    const SizedBox(height: 24),
                    Text(
                      '$error',
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.ltr,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
