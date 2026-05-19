typedef JsonMap = Map<String, dynamic>;

abstract final class PilotKitResponse {
  static JsonMap ok([JsonMap data = const <String, dynamic>{}]) {
    return <String, dynamic>{'status': 'Success', ...data};
  }

  static JsonMap error(Object error, [StackTrace? stackTrace]) {
    return <String, dynamic>{
      'status': 'Error',
      'error': error.toString(),
      if (stackTrace != null) 'stackTrace': stackTrace.toString(),
    };
  }
}
