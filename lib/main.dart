import 'package:material_ui/material_ui.dart';

import 'ui/inspector_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AgroCampoInspectorApp());
}

class AgroCampoInspectorApp extends StatelessWidget {
  const AgroCampoInspectorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AgroCampo Inspector',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B5E20),
          brightness: Brightness.light,
        ),
      ),
      home: const InspectorScreen(),
    );
  }
}
