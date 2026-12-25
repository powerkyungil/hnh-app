import 'dart:async';
import 'package:flutter/material.dart';
import '../data/attendance.dart';

/// 한국의 현재 시각이 바뀔 때마다(분 단위) [builder]를 다시 그린다.
class ClockWidget extends StatefulWidget {
  final Widget Function(BuildContext context, DateTime now) builder;
  const ClockWidget({super.key, required this.builder});

  @override
  State<ClockWidget> createState() => _ClockWidgetState();
}

class _ClockWidgetState extends State<ClockWidget> {
  late Timer _timer;
  late DateTime _currentTime;

  @override
  void initState() {
    super.initState();
    _currentTime = koreaNow();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final now = koreaNow();
      if (mounted && (now.minute != _currentTime.minute || now.hour != _currentTime.hour)) {
        setState(() => _currentTime = now);
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, koreaNow());
}
