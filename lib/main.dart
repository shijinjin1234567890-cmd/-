import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'daily_scene.dart';
import 'db.dart';
import 'home.dart';
import 'splash.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(await LoveDiaryApp.load());
}

class LoveDiaryApp extends StatefulWidget {
  const LoveDiaryApp({
    super.key,
    required this.initialScene,
    required this.random,
  });
  final DailyScene initialScene;
  final bool random;

  static Future<LoveDiaryApp> load() async {
    DailyScene? chosen;
    String? previous;
    try {
      final fixed = await DB.getSetting('watercolor_fixed');
      chosen = DailyScene.values.where((s) => s.name == fixed).firstOrNull;
      previous = await DB.getSetting('watercolor_last');
    } catch (error) {
      debugPrint('Theme preferences unavailable: $error');
    }
    final scene = chosen ?? DailyScene.randomExcept(previous);
    try {
      await DB.setSetting('watercolor_last', scene.name);
    } catch (error) {
      debugPrint('Could not remember theme: $error');
    }
    return LoveDiaryApp(initialScene: scene, random: chosen == null);
  }

  @override
  State<LoveDiaryApp> createState() => _LoveDiaryAppState();
}

class _LoveDiaryAppState extends State<LoveDiaryApp> {
  late DailyScene scene = widget.initialScene;
  late bool random = widget.random;
  bool intro = true;
  final messages = GlobalKey<ScaffoldMessengerState>();

  Future<void> changeScene(DailyScene? fixed) async {
    final next = fixed ?? DailyScene.randomExcept(scene.name);
    setState(() {
      scene = next;
      random = fixed == null;
    });
    try {
      await DB.setSetting('watercolor_fixed', fixed?.name ?? '');
      await DB.setSetting('watercolor_last', next.name);
    } catch (_) {
      messages.currentState?.showSnackBar(
        const SnackBar(content: Text('主题已切换，偏好保存失败')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '我们的恋爱日记',
      scaffoldMessengerKey: messages,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: scene.ink)
            .copyWith(primary: scene.ink),
        scaffoldBackgroundColor: Color.lerp(Colors.white, scene.ink, .045),
      ),
      home: intro
          ? SplashScreen(
              scene: scene,
              onDone: () => setState(() => intro = false),
            )
          : HomePage(scene: scene, random: random, onSceneChanged: changeScene),
    );
  }
}
