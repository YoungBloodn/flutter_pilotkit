import 'package:flutter/widgets.dart';

class NavigationDriver {
  NavigatorState? _navigator() {
    NavigatorState? result;
    void visit(Element element) {
      if (result != null) return;
      if (element is StatefulElement && element.state is NavigatorState) {
        result = element.state as NavigatorState;
        return;
      }
      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
    return result;
  }

  Future<Map<String, dynamic>> navigate(
    String action, {
    String? route,
    Map<String, dynamic>? arguments,
  }) async {
    final navigator = _navigator();
    if (navigator == null) {
      throw StateError('No NavigatorState found in the element tree.');
    }

    switch (action) {
      case 'push':
        _requireRoute(action, route);
        await navigator.pushNamed(route!, arguments: arguments);
      case 'replace':
      case 'pushReplacement':
        _requireRoute(action, route);
        await navigator.pushReplacementNamed(route!, arguments: arguments);
      case 'pop':
        navigator.pop(arguments);
      case 'popUntil':
        _requireRoute(action, route);
        navigator.popUntil(ModalRoute.withName(route!));
      default:
        throw ArgumentError('Unsupported navigation action: $action');
    }

    return <String, dynamic>{
      'message': 'Navigation action "$action" completed.',
    };
  }

  void _requireRoute(String action, String? route) {
    if (route == null || route.isEmpty) {
      throw ArgumentError('Route is required for navigation action "$action".');
    }
  }
}
