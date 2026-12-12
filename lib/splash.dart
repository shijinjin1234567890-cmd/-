import 'dart:async';

import 'package:flutter/material.dart';

import 'daily_scene.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.scene, required this.onDone});
  final DailyScene scene;
  final VoidCallback onDone;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? timer;
  bool finished = false;

  void finish() {
    if (!mounted || finished) return;
    finished = true;
    timer?.cancel();
    widget.onDone();
  }

  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(milliseconds: 3800), finish);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(AssetImage(widget.scene.banner), context);
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => finish());
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: finish,
      child: ColoredBox(
        color: const Color(0xFFFDFCFA),
        child: Image.asset(
          widget.scene.intro,
          fit: BoxFit.contain,
          semanticLabel: '${widget.scene.label}，轻触跳过',
          frameBuilder: (context, child, frame, sync) {
            if (frame == 0) {
              timer?.cancel();
              timer = Timer(const Duration(milliseconds: 2830), finish);
            }
            return child;
          },
          errorBuilder: (context, error, stack) {
            WidgetsBinding.instance.addPostFrameCallback((_) => finish());
            return const SizedBox.expand();
          },
        ),
      ),
    );
  }
}
