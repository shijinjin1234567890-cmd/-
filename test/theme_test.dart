import 'package:sqflite/sqflite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:love_diary/main.dart';
import 'package:love_diary/db.dart';
import 'package:love_diary/daily_scene.dart';
import 'package:love_diary/splash.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 test('20 different matching pairs, shuffle and fixed',() async{
  SharedPreferences.setMockInitialValues({});
  expect(DailyScene.values.length,20);
  for(final scene in DailyScene.values){
    for(final path in [scene.intro,scene.still,scene.banner]){
      final asset=await rootBundle.load(path);
      expect(String.fromCharCodes(asset.buffer.asUint8List(asset.offsetInBytes,6)), 'GIF89a');
    }
    await DB.setSetting('watercolor_fixed',scene.name);
    expect((await LoveDiaryApp.load()).initialScene,scene);
    await DB.setSetting('watercolor_fixed','');
    expect((await LoveDiaryApp.load()).initialScene,isNot(scene));
  }
 });
 testWidgets('startup, select, persist, shuffle, calendar', (tester)async{
  SharedPreferences.setMockInitialValues({});
  databaseFactory=databaseFactorySqflitePlugin;
  tester.view.physicalSize=const Size(360,700);
  tester.view.devicePixelRatio=1;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('com.tekartik.sqflite'),(call)async{
    if(call.method=='getDatabasesPath')return '/mock';
    if(call.method=='openDatabase')return 1;
    if(call.method=='query'){
      if(call.arguments['sql'].toString().contains('user_version'))return {'columns':['user_version'],'rows':[[2]]};
      return {'columns':[],'rows':[]};
    }
    return null;
  });
  await tester.pumpWidget(await LoveDiaryApp.load());
  expect(find.byType(SplashScreen),findsOneWidget);
  await tester.tap(find.byType(SplashScreen));
  await tester.pump();
  await tester.pump(const Duration(milliseconds:500));
  expect(find.byTooltip('切换主题'),findsOneWidget);
  await tester.tap(find.byTooltip('切换主题'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds:600));
  await tester.tap(find.text('早安泡泡'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds:600));
  expect((await LoveDiaryApp.load()).initialScene,DailyScene.morning);
  expect(tester.widget<SceneArt>(find.byType(SceneArt)).scene,DailyScene.morning);
  await tester.tap(find.byType(SceneArt));
  await tester.pump();
  await tester.pump(const Duration(milliseconds:600));
  await tester.tap(find.text('每次启动随机'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds:600));
  expect(tester.widget<SceneArt>(find.byType(SceneArt)).scene,isNot(DailyScene.morning));
  expect((await LoveDiaryApp.load()).random,true);
  await tester.tap(find.text('日历'));
  await tester.pump();
  expect(find.text('复位'),findsOneWidget);
  await tester.pumpWidget(const SizedBox());
 });
}

