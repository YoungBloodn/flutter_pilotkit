import 'package:flutter/material.dart';
import 'package:flutter_pilotkit_claw/flutter_pilotkit_claw.dart';

void main() {
  FlutterPilotKitBinding.captureLogs(() {
    FlutterPilotKitBinding.ensureInitialized(
      const FlutterPilotKitConfiguration(
        enableRebuildTracking: true,
        showTapFeedback: true,
      ),
    );
    FlutterPilotKitBinding.addLog('example:boot');
    runApp(const RepaintBoundary(child: PilotExampleApp()));
  });
}

class PilotExampleApp extends StatelessWidget {
  const PilotExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter PilotKit',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      routes: {
        '/': (_) => const HomePage(),
        '/forms': (_) => const FormsPage(),
        '/gestures': (_) => const GesturesPage(),
        '/long': (_) => const LongListPage(),
      },
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flutter PilotKit')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton(
            key: const ValueKey('open_forms'),
            onPressed: () => Navigator.pushNamed(context, '/forms'),
            child: const Text('Forms'),
          ),
          FilledButton(
            key: const ValueKey('open_gestures'),
            onPressed: () => Navigator.pushNamed(context, '/gestures'),
            child: const Text('Gestures'),
          ),
          FilledButton(
            key: const ValueKey('open_long_list'),
            onPressed: () => Navigator.pushNamed(context, '/long'),
            child: const Text('Long List'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const ValueKey('log_button'),
        onPressed: () =>
            FlutterPilotKitBinding.addLog('example:floating-action'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class FormsPage extends StatefulWidget {
  const FormsPage({super.key});

  @override
  State<FormsPage> createState() => _FormsPageState();
}

class _FormsPageState extends State<FormsPage> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forms')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              key: const ValueKey('name_input'),
              controller: controller,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('submit_form'),
              onPressed: () {
                FlutterPilotKitBinding.addLog('form:submit:${controller.text}');
                setState(() {});
              },
              child: const Text('Submit'),
            ),
            Text('Value: ${controller.text}',
                key: const ValueKey('form_value')),
          ],
        ),
      ),
    );
  }
}

class GesturesPage extends StatefulWidget {
  const GesturesPage({super.key});

  @override
  State<GesturesPage> createState() => _GesturesPageState();
}

class _GesturesPageState extends State<GesturesPage> {
  Offset offset = Offset.zero;
  int longPresses = 0;
  int doubleTaps = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestures')),
      body: Center(
        child: GestureDetector(
          key: const ValueKey('gesture_target'),
          onPanUpdate: (details) => setState(() => offset += details.delta),
          onLongPress: () => setState(() => longPresses++),
          onDoubleTap: () => setState(() => doubleTaps++),
          child: Container(
            width: 180,
            height: 120,
            alignment: Alignment.center,
            color: Colors.teal.shade100,
            child: Text(
                'drag ${offset.dx.toStringAsFixed(0)}, ${offset.dy.toStringAsFixed(0)}\nlong $longPresses double $doubleTaps'),
          ),
        ),
      ),
    );
  }
}

class LongListPage extends StatelessWidget {
  const LongListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Long List')),
      body: ListView.builder(
        itemCount: 80,
        itemBuilder: (context, index) => ListTile(
          key: ValueKey('row_$index'),
          title: Text('Row $index'),
        ),
      ),
    );
  }
}
