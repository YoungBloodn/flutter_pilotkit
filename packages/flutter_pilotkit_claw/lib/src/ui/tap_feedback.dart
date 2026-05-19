import 'dart:async';

import 'package:flutter/widgets.dart';

class TapFeedbackController extends ChangeNotifier {
  Offset? _position;
  Timer? _timer;

  Offset? get position => _position;

  void show(Offset position) {
    _timer?.cancel();
    _position = position;
    notifyListeners();
    _timer = Timer(const Duration(milliseconds: 500), () {
      _position = null;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class TapFeedbackOverlay extends StatelessWidget {
  const TapFeedbackOverlay({super.key, required this.controller});

  final TapFeedbackController controller;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final position = controller.position;
          if (position == null) return const SizedBox.shrink();
          return Stack(
            children: [
              Positioned(
                left: position.dx - 12,
                top: position.dy - 12,
                width: 24,
                height: 24,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xffff3b30).withOpacity(0.35),
                    border: Border.all(
                      color: const Color(0xffff3b30),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
