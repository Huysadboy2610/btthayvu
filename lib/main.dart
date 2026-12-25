import 'package:material_ui/material_ui.dart';

import 'screens/calculator_screen.dart';
import 'screens/detail_screen.dart';
import 'state/calculator_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = CalculatorStore();
  await store.load();
  runApp(SmartCalculatorApp(store: store));
}

class SmartCalculatorApp extends StatelessWidget {
  const SmartCalculatorApp({
    super.key,
    required this.store,
    this.onShareOverride,
    this.onLaunchUrlOverride,
  });

  final CalculatorStore store;
  final ShareCallback? onShareOverride;
  final LaunchUrlCallback? onLaunchUrlOverride;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'Smart Calculator',
          debugShowCheckedModeBanner: false,
          themeMode: store.themeMode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E88E5),
              brightness: Brightness.light,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E88E5),
              brightness: Brightness.dark,
            ),
          ),
          home: CalculatorScreen(
            store: store,
            onShareOverride: onShareOverride,
            onLaunchUrlOverride: onLaunchUrlOverride,
          ),
        );
      },
    );
  }
}
