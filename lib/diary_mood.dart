import 'package:flutter/material.dart';

// Emoji remain the storage keys so existing diary entries need no migration.
const diaryMoods = {
  '😊': (tile: 0, label: '开心', hint: '今天有什么事，让你忍不住笑了？', tint: Color(0xFFFFF0CF)),
  '🥰': (tile: 1, label: '甜蜜', hint: '今天哪个瞬间，甜得想记下来？', tint: Color(0xFFFFE2E4)),
  '😌': (tile: 2, label: '平静', hint: '今天有哪一刻，想让时间慢一点？', tint: Color(0xFFDFF1EB)),
  '😢': (tile: 3, label: '难过', hint: '今天最想被谁抱一抱？', tint: Color(0xFFE4EDFA)),
  '😤': (tile: 4, label: '生气', hint: '那一刻，你最想让对方明白什么？', tint: Color(0xFFFFE4D6)),
  '😴': (tile: 5, label: '困了', hint: '睡前还想留下一句什么话？', tint: Color(0xFFECE7F7)),
  '🥺': (tile: 6, label: '想你', hint: '今天看到什么，突然很想你？', tint: Color(0xFFFBE4EC)),
  '😳': (tile: 7, label: '心动', hint: '你做了什么，让我心跳漏了一拍？', tint: Color(0xFFFFDCD9)),
  '🤗': (tile: 8, label: '安心', hint: '哪件小事让你觉得，有你真好？', tint: Color(0xFFE0F0DB)),
  '🤩': (tile: 9, label: '期待', hint: '下次见面，最想一起做什么？', tint: Color(0xFFFFF0CA)),
  '😞': (tile: 10, label: '委屈', hint: '刚才没能说出口的那句话是什么？', tint: Color(0xFFE5E7F9)),
  '🍋': (tile: 11, label: '吃醋', hint: '心里酸了一下，是想要怎样的偏爱？', tint: Color(0xFFF0F2CF)),
  '😽': (tile: 12, label: '撒娇', hint: '今天最想赖在你身边做什么？', tint: Color(0xFFFFE6EE)),
  '🎁': (tile: 13, label: '惊喜', hint: '今天哪件小事完全出乎你的意料？', tint: Color(0xFFDDF4EC)),
  '👑': (tile: 14, label: '得意', hint: '今天做成了什么，想听你夸一夸？', tint: Color(0xFFFFF1C9)),
  '💐': (tile: 15, label: '感动', hint: '你记住了我的哪个小习惯？', tint: Color(0xFFFFE6DB)),
  '🪫': (tile: 16, label: '疲惫', hint: '今天的电量都花在哪儿了？', tint: Color(0xFFE8EBF3)),
  '😰': (tile: 17, label: '紧张', hint: '哪件事让你想牵紧我的手？', tint: Color(0xFFDFF0FF)),
  '❤️‍🩹': (tile: 18, label: '和好', hint: '哪一句话，让我们又靠近了一点？', tint: Color(0xFFFFDFE3)),
  '👋': (tile: 19, label: '不舍', hint: '分别前，如果再多五分钟，你想做什么？', tint: Color(0xFFF6E7D5)),
};

class DiaryMoodArt extends StatelessWidget {
  const DiaryMoodArt(this.value, {super.key, this.width = 48});

  final String value;
  final double width;

  @override
  Widget build(BuildContext context) {
    final mood = diaryMoods[value];
    if (mood == null) return Text(value);

    // Each painting has slightly different gutters. Use source pixels
    // to keep adjacent characters outside the visible frame.
    final more = mood.tile >= 12;
    final row = mood.tile ~/ 4;
    final col = mood.tile % 4;
    final x = switch (row) {
      2 => const [0, 380, 760, 1138][col],
      3 || 4 => const [0, 485, 979, 1480][col],
      _ => 384 * col,
    };
    final y = const [27, 357, 704, 14, 405][row];
    final scale = width / (more ? 498 : 384);
    return Semantics(
      label: mood.label,
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: width,
          height: (more ? 371 : 286) * scale,
          child: Stack(
            children: [
              Positioned(
                left: -x * scale,
                top: -y * scale,
                width: (more ? 1983 : 1536) * scale,
                height: (more ? 793 : 1024) * scale,
                child: Image.asset(
                  more ? 'assets/watercolor/moods_more.png' : 'assets/watercolor/moods.png',
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
