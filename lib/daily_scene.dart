import 'dart:math' as math;

import 'package:flutter/material.dart';

enum DailyScene {
  morning('早安泡泡', 0xFF537BA2),
  dumplings('包饺子', 0xFF798746),
  linen('晾床单', 0xFF547FA5),
  movie('沙发影院', 0xFFAA6445),
  market('早市买菜', 0xFF76853D),
  ride('双人骑行', 0xFFB35D42),
  laundry('袜子去哪了', 0xFF477F78),
  bus('等车的时候', 0xFFA26338),
  plant('给绿植搬家', 0xFF5F8245),
  shelf('拼个书架', 0xFF52698C),
  sketch('画里的你', 0xFF95614F),
  game('双人通关', 0xFF816099),
  spring('樱花饭团', 0xFFAC576D),
  summer('夏夜冰棒', 0xFF397B82),
  autumn('分烤红薯', 0xFFB25C2B),
  winter('雪人围巾', 0xFF526D97),
  trip('旅行收藏箱', 0xFF317D92),
  rain('雨天小铺', 0xFF527C64),
  bread('面包出炉', 0xFFB7563E),
  radio('晚安电台', 0xFF7861A4);

  const DailyScene(this.label, this.rgb);
  final String label;
  final int rgb;
  Color get ink => Color(rgb);
  String get intro => 'assets/watercolor/$name.gif';
  String get banner => 'assets/watercolor/$name-home.gif';
  String get still => 'assets/watercolor/$name-still.gif';
  static DailyScene randomExcept(String? previous) {
    final choices = values.where((scene) => scene.name != previous).toList();
    return choices[math.Random().nextInt(choices.length)];
  }
}

class SceneArt extends StatelessWidget {
  const SceneArt(this.scene, {super.key, this.animate = true});
  final DailyScene scene;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final moving =
        animate &&
        TickerMode.of(context) &&
        !MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: Image.asset(
        moving ? scene.banner : scene.still,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stack) =>
            Center(child: Text(scene.label)),
      ),
    );
  }
}

Future<void> chooseScene(
  BuildContext context,
  DailyScene current,
  bool random,
  ValueChanged<DailyScene?> onChanged,
) async {
  final choice = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (context) => FractionallySizedBox(
      heightFactor: .82,
      child: Column(
        children: [
          const Text(
            '羁绊 · 日常主题',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          ListTile(
            leading: const Icon(Icons.shuffle),
            title: const Text('每次启动随机'),
            subtitle: Text('当前 · ${current.label}'),
            trailing: random ? const Icon(Icons.check_circle) : null,
            onTap: () => Navigator.pop(context, -1),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 36),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.2,
              ),
              itemCount: DailyScene.values.length,
              itemBuilder: (context, index) {
                final scene = DailyScene.values[index];
                final selected = !random && scene == current;
                return InkWell(
                  onTap: () => Navigator.pop(context, index),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: selected ? scene.ink : const Color(0xFFECE5DE),
                        width: selected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Expanded(child: SceneArt(scene, animate: false)),
                        Text(
                          scene.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: scene.ink),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
  if (choice != null && context.mounted)
    onChanged(choice < 0 ? null : DailyScene.values[choice]);
}
