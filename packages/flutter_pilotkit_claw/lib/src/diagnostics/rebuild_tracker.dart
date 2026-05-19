import 'package:flutter/scheduler.dart';

class RebuildTracker {
  RebuildTracker._();

  static RebuildTracker? _instance;

  static RebuildTracker ensureInstalled() {
    return _instance ??= RebuildTracker._();
  }

  static RebuildTracker? get instance => _instance;

  final Map<String, int> _counts = <String, int>{};
  int _frame = 0;
  bool _scheduled = false;

  void record(String type, String? key) {
    final id = key == null || key.isEmpty ? type : '$type#$key';
    _counts[id] = (_counts[id] ?? 0) + 1;
    if (!_scheduled) {
      _scheduled = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _frame++;
        _scheduled = false;
      });
    }
  }

  Map<String, dynamic> snapshot({int topLimit = 20}) {
    final total = _counts.values.fold<int>(0, (sum, count) => sum + count);
    final top = _counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return <String, dynamic>{
      'enabled': true,
      'frame': _frame,
      'total': total,
      'top': top.take(topLimit).map((entry) {
        final parts = entry.key.split('#');
        return <String, dynamic>{
          'type': parts.first,
          if (parts.length > 1) 'key': parts.sublist(1).join('#'),
          'count': entry.value,
          'percent': total == 0
              ? '0.0'
              : (entry.value * 100 / total).toStringAsFixed(1),
        };
      }).toList(),
    };
  }

  void clear() => _counts.clear();
}
