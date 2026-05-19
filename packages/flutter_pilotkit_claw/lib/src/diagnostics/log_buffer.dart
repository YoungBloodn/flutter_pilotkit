import 'dart:collection';

class LogBuffer {
  LogBuffer({required this.capacity});

  static LogBuffer? _current;

  static LogBuffer? get current => _current;

  final int capacity;
  final Queue<String> _entries = Queue<String>();

  void install() {
    _current = this;
  }

  void add(String message, {bool isError = false}) {
    final prefix = isError ? '[error]' : '[log]';
    _entries.addLast('$prefix $message');
    while (_entries.length > capacity) {
      _entries.removeFirst();
    }
  }

  List<String> snapshot() => List<String>.unmodifiable(_entries);

  void clear() => _entries.clear();

  static void addStatic(String message, {bool isError = false}) {
    _current?.add(message, isError: isError);
  }
}
