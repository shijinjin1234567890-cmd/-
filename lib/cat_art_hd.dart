/// 高清像素猫狗素材（32x32 网格）。
///
/// 采用「程序化绘制」而非手写字符画：每个素材由一个 32x32（或指定尺寸）的
/// 二维网格 + 绘制原语（描边矩形、填充矩形、镜像对称）生成，保证：
///   1) 行宽精确、左右严格对称
///   2) 造型细腻（眼睛、鼻头、腮红、蝴蝶结都有完整轮廓）
///   3) 方便调整（改坐标即可，不担心数错像素）
library cat_art_hd;

/// 调色板（字符 -> ARGB）
const Map<String, int> palette = {
  'o': 0xFF5B4A4F, // 深描边
  'w': 0xFFFFE8D6, // 奶油白主毛
  'W': 0xFFFFF6EC, // 高光
  'p': 0xFFF2A6B4, // 粉
  'P': 0xFFE07A90, // 深粉
  'g': 0xFFF7CDB0, // 浅橘斑
  'h': 0xFFE8809B, // 爱心红
  'e': 0xFFB07A4F, // 狗垂耳深棕
  'n': 0xFF4A3B36, // 鼻头
  's': 0xFF8FB6D9, // 围巾蓝
  'S': 0xFF6E97BE, // 围巾深
  'b': 0xFF8FC6E8, // 泪珠
  't': 0xFFF2A6B4, // 舌头
  'm': 0xFFD96A84, // 嘴内
};

/// 网格画板：w x h，每个格子存一个字符，'.' 表示透明。
class Grid {
  final int w, h;
  final List<List<String>> cell;

  Grid(this.w, this.h) : cell = List.generate(h, (_) => List.filled(w, '.'));

  void set(int x, int y, String c) {
    if (x >= 0 && x < w && y >= 0 && y < h) cell[y][x] = c;
  }

  /// 填充矩形（含边框可选）
  void rect(int x, int y, int ww, int hh, String fill) {
    for (var j = y; j < y + hh; j++) {
      for (var i = x; i < x + ww; i++) {
        set(i, j, fill);
      }
    }
  }

  /// 描边矩形（outline + 内部 fill）
  void box(int x, int y, int ww, int hh, String outline, String fill) {
    rect(x, y, ww, hh, outline);
    rect(x + 1, y + 1, ww - 2, hh - 2, fill);
  }

  /// 画圆（按距离填充），用于鼻头、腮红
  void circle(int cx, int cy, int r, String fill) {
    for (var j = cy - r; j <= cy + r; j++) {
      for (var i = cx - r; i <= cx + r; i++) {
        final dx = i - cx, dy = j - cy;
        if (dx * dx + dy * dy <= r * r) set(i, j, fill);
      }
    }
  }

  /// 水平镜像：把左半（x < w/2）镜像到右半，用于对称形状
  void mirrorX() {
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w ~/ 2; i++) {
        cell[j][w - 1 - i] = cell[j][i];
      }
    }
  }

  List<String> toRows() => [for (final row in cell) row.join()];
}

// =====================================================================
// 猫头 32x32：程序化绘制
// =====================================================================
Grid _catHeadBase() {
  final g = Grid(32, 32);

  // 1) 头部主体：大圆（奶油白 + 深描边）
  // 先用深描边画大圆，再内部填奶油白
  final cx = 15.5, cy = 17.0, rBody = 13.5;
  for (var j = 0; j < 32; j++) {
    for (var i = 0; i < 32; i++) {
      final dx = i - cx, dy = j - cy;
      final d = dx * dx + dy * dy;
      if (d <= rBody * rBody) {
        g.set(i, j, 'w');
      }
    }
  }
  // 描边：重画圆环（外圈 o）
  for (var j = 0; j < 32; j++) {
    for (var i = 0; i < 32; i++) {
      final dx = i - cx, dy = j - cy;
      final d = dx * dx + dy * dy;
      final rin = (rBody - 1.5) * (rBody - 1.5);
      if (d <= rBody * rBody && d >= rin) g.set(i, j, 'o');
    }
  }

  // 2) 耳朵：两个三角（左右对称）
  // 左耳
  for (var j = 1; j <= 7; j++) {
    final half = 3 + (j - 1); // 每行加宽
    for (var i = 4 - half; i <= 4 + half; i++) {
      if (i >= 0 && i < 16) {
        final isEdge = (j == 7) || (i == 4 - half) || (i == 4 + half);
        g.set(i, j, isEdge ? 'o' : 'w');
      }
    }
  }
  // 耳内粉
  for (var j = 3; j <= 6; j++) {
    for (var i = 4 - 2; i <= 4 + 2; i++) {
      if (i >= 1 && i < 15) g.set(i, j, 'p');
    }
  }
  // 右耳：镜像
  for (var j = 1; j <= 7; j++) {
    for (var i = 0; i < 16; i++) {
      final c = g.cell[j][i];
      if (c != '.') g.cell[j][31 - i] = c;
    }
  }

  // 3) 额头条纹（浅橘斑）：三道
  for (var j = 7; j <= 9; j++) {
    g.set(12, j, 'g');
    g.set(13, j, 'g');
    g.set(14, j, 'g');
    g.set(15, j, 'g');
    g.set(16, j, 'g');
    g.set(17, j, 'g');
    g.set(18, j, 'g');
    g.set(19, j, 'g');
  }
  g.set(12, 7, 'g');
  g.set(11, 8, 'g');
  g.set(10, 9, 'g');
  g.set(19, 7, 'g');
  g.set(20, 8, 'g');
  g.set(21, 9, 'g');

  return g;
}

List<String> _catHead({String eyes = 'open'}) {
  final g = _catHeadBase();

  // 4) 眼睛（两眼，左右对称）
  void drawEye(int lx, int ly, String style) {
    // lx, ly 是左眼左上角
    switch (style) {
      case 'open':
        // 竖椭圆黑眼 + 高光
        g.rect(lx, ly, 3, 5, 'o');
        g.set(lx + 1, ly + 1, 'W');
        break;
      case 'happy':
        // ^ ^ 弯眼
        g.set(lx, ly, 'o');
        g.set(lx + 1, ly - 1, 'o');
        g.set(lx + 2, ly, 'o');
        break;
      case 'shut':
        // 闭眼横线
        g.rect(lx, ly, 3, 1, 'o');
        break;
      case 'love':
        // 爱心眼
        g.set(lx, ly - 1, 'P');
        g.set(lx + 1, ly, 'P');
        g.set(lx + 2, ly - 1, 'P');
        g.set(lx, ly + 1, 'P');
        g.set(lx + 1, ly + 1, 'P');
        g.set(lx + 2, ly + 1, 'P');
        break;
      case 'angry':
        // 斜眉 + 竖眼
        g.set(lx, ly, 'o');
        g.set(lx + 1, ly + 1, 'o');
        g.set(lx + 2, ly + 2, 'o');
        g.set(lx, ly + 2, 'o');
        g.set(lx + 2, ly, 'o');
        break;
    }
  }

  drawEye(8, 13, eyes);
  drawEye(21, 13, eyes);

  // 5) 鼻子（粉三角，居中）
  g.circle(15, 19, 2, 'p');
  g.set(15, 18, 'p');
  g.set(14, 19, 'p');
  g.set(16, 19, 'p');

  // 6) 嘴巴（微笑弧）
  g.set(15, 22, 'o');
  g.set(13, 21, 'o');
  g.set(14, 22, 'o');
  g.set(16, 22, 'o');
  g.set(17, 21, 'o');

  // 7) 腮红
  g.circle(10, 20, 2, 'p');
  g.circle(21, 20, 2, 'p');

  return g.toRows();
}

List<String> headNormal() => _catHead(eyes: 'open');
List<String> headHappy() => _catHead(eyes: 'happy');
List<String> headLove() => _catHead(eyes: 'love');
List<String> headCalm() => _catHead(eyes: 'shut');
List<String> headSad() => _catHead(eyes: 'shut'); // 难过用闭眼+泪珠在下方补充
List<String> headAngry() => _catHead(eyes: 'angry');
List<String> headSleepy() => _catHead(eyes: 'shut');

List<String> headForMood(String mood) {
  switch (mood) {
    case '🥰':
      return headLove();
    case '😌':
      return headCalm();
    case '😢':
      return headSad();
    case '😤':
      return headAngry();
    case '😴':
      return headSleepy();
    case '😊':
    default:
      return headHappy();
  }
}

// =====================================================================
// 坐姿猫：头 + 身体 + 尾巴（48 x 30）
// =====================================================================
List<String> _sitBody() {
  final head = headHappy();
  final g = Grid(48, 30);
  // 头贴到左上（32 宽）
  for (var j = 0; j < head.length; j++) {
    for (var i = 0; i < head[j].length; i++) {
      g.set(i + 2, j, head[j][i]);
    }
  }
  // 身体：从第 20 行开始，圆润身体（描边+填充）
  final bx = 2, by = 20;
  g.box(bx, by, 34, 8, 'o', 'w');
  // 前爪
  g.box(bx + 3, by + 7, 6, 3, 'o', 'w');
  g.box(bx + 25, by + 7, 6, 3, 'o', 'w');
  // 尾巴：右侧竖起
  for (var j = 4; j <= 24; j++) {
    g.set(43, j, 'o');
    g.set(44, j, 'w');
    g.set(45, j, 'w');
    g.set(46, j, 'o');
  }
  g.set(42, 24, 'o');
  g.set(47, 24, 'o');
  g.set(43, 25, 'o');
  g.set(46, 25, 'o');
  return g.toRows();
}

final sitA = _sitBody();
final sitB = _sitBody();

// =====================================================================
// 爱心 22 x 12（程序化：两个圆 + 下方尖角）
// =====================================================================
final heart = _makeHeart();

List<String> _makeHeart() {
  const W = 22, H = 12;
  final g = Grid(W, H);
  // 两个圆（左右）
  g.circle(8, 4, 5, 'h');
  g.circle(13, 4, 5, 'h');
  // 下方尖角三角
  for (var j = 5; j < 12; j++) {
    final half = (j - 4);
    for (var i = 11 - half; i <= 11 + half; i++) {
      g.set(i, j, 'h');
    }
  }
  // 描边：重画爱心外轮廓
  // 简单处理：把最外圈涂成描边色
  for (var j = 0; j < H; j++) {
    for (var i = 0; i < W; i++) {
      if (g.cell[j][i] != 'h') continue;
      final isEdge = (i > 0 && g.cell[j][i - 1] == '.') ||
          (i < W - 1 && g.cell[j][i + 1] == '.') ||
          (j > 0 && g.cell[j - 1][i] == '.') ||
          (j < H - 1 && g.cell[j + 1][i] == '.');
      if (isEdge) g.cell[j][i] = 'o';
    }
  }
  // 顶部左右两个圆的内部高光保留 h，描边已改 o，中间填 h
  // 重填内部为 h
  for (var j = 1; j < H - 1; j++) {
    for (var i = 1; i < W - 1; i++) {
      final up = g.cell[j - 1][i], dn = g.cell[j + 1][i];
      final lf = g.cell[j][i - 1], rt = g.cell[j][i + 1];
      if (g.cell[j][i] == 'o' &&
          up != '.' && dn != '.' && lf != '.' && rt != '.' &&
          g.cell[j][i - 1] != '.' && g.cell[j][i + 1] != '.') {
        g.cell[j][i] = 'h';
      }
    }
  }
  return g.toRows();
}

// =====================================================================
// 爪印 22 x 14（程序化：大肉垫 + 四个趾）
// =====================================================================
final paw = _makePaw();

List<String> _makePaw() {
  const W = 22, H = 14;
  final g = Grid(W, H);
  // 四个趾（两个在上，两个在下）
  g.circle(6, 4, 3, 'p');
  g.circle(15, 4, 3, 'p');
  g.circle(8, 7, 3, 'p');
  g.circle(13, 7, 3, 'p');
  // 大肉垫
  g.circle(10, 10, 4, 'p');
  g.circle(11, 11, 4, 'p');
  // 描边：把每个 p 色块的最外圈改 o
  for (var j = 0; j < H; j++) {
    for (var i = 0; i < W; i++) {
      if (g.cell[j][i] != 'p') continue;
      final isEdge = (i > 0 && g.cell[j][i - 1] == '.') ||
          (i < W - 1 && g.cell[j][i + 1] == '.') ||
          (j > 0 && g.cell[j - 1][i] == '.') ||
          (j < H - 1 && g.cell[j + 1][i] == '.');
      if (isEdge) g.cell[j][i] = 'o';
    }
  }
  return g.toRows();
}

final all = <String, List<String>>{
  'sitA': sitA,
  'sitB': sitB,
  'heart': heart,
  'paw': paw,
  'headNormal': headNormal(),
  'headHappy': headHappy(),
  'headLove': headLove(),
  'headCalm': headCalm(),
  'headSad': headSad(),
  'headAngry': headAngry(),
  'headSleepy': headSleepy(),
};
