import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_loom/core/di/injection_container.dart';
import 'package:task_loom/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    // Mock path_provider platform channel for widget testing environment
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async {
        if (methodCall.method == 'getApplicationDocumentsDirectory') {
          return '.';
        }
        return null;
      },
    );
  });

  setUp(() async {
    dotenv.testLoad(fileInput: 'GEMINI_API_KEY=test_key');
    await getIt.reset();
    await initInjection();
  });

  testWidgets('TaskLoomApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const TaskLoomApp());

    // Verify that TaskLoom AI Agent app bar title renders
    expect(find.text('TaskLoom - AI Agent'), findsOneWidget);
  });
}
