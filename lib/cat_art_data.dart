/// 像素猫咪素材数据（纯 Dart，不依赖 Flutter，方便工具脚本直接读取生成预览）。
///
/// 每个字符 = 1 个像素。调色板：
///   o 描边   w 毛色   p 粉色(耳内/鼻子/腮红)   g 条纹
///   b 泪珠   h 爱心   m 嘴巴内侧
/// `.` 表示透明。
/// 注意：相邻的字符串字面量会自动拼接，这里按"色块"分段写，方便数像素。
class CatArt {
  CatArt._();

  static const Map<String, int> palette = {
    'o': 0xFF5B4A4F,
    'w': 0xFFFFE8D6,
    'p': 0xFFF2A6B4,
    'g': 0xFFF7CDB0,
    'b': 0xFF8FC6E8,
    'h': 0xFFE8809B,
    'm': 0xFFE8809B,
    // 小狗新增：e 垂耳深棕  n 鼻头  t 舌头  s 围巾蓝
    'e': 0xFFB07A4F,
    'n': 0xFF4A3B36,
    't': 0xFFF2A6B4,
    's': 0xFF8FB6D9,
  };

  // ---------- 猫头（16 宽）基础行 ----------
  static const h0 = '..' 'oo' '........' 'oo' '..'; // 耳尖
  static const h1 = '.' 'o' 'ww' 'o' '......' 'o' 'ww' 'o' '.';
  static const h2 = '.' 'o' 'w' 'p' 'w' 'o' '....' 'o' 'w' 'p' 'w' 'o' '.';
  static const h3 = '.' 'o' 'wwww' 'oooo' 'wwww' 'o' '.';
  static const h4 = '.' 'o' 'www' 'gg' 'ww' 'gg' 'www' 'o' '.'; // 额头条纹
  static const h5 = 'o' 'wwwwwwwwwwwwww' 'o';
  static const eye = 'o' 'www' 'oo' 'wwww' 'oo' 'www' 'o';
  static const shut = h5; // 闭眼
  static const nose = 'o' 'wwwwww' 'pp' 'wwwwww' 'o';
  static const mouth = 'o' 'wwwww' 'o' 'ww' 'o' 'wwwww' 'o';
  static const blush = 'o' 'ww' 'p' 'wwwwwwww' 'p' 'ww' 'o';
  static const chin = '.' 'o' 'wwwwwwwwwwww' 'o' '.';
  static const bottom = '..' 'oooooooooooo' '..';

  static List<String> _head({
    String r5 = h5,
    String r6 = eye,
    String r7 = eye,
    String r8 = nose,
    String r9 = mouth,
  }) {
    return [h0, h1, h2, h3, h4, r5, r6, r7, r8, r9, blush, chin, bottom];
  }

  // ---------- 各心情的猫脸（16 宽 x 13 高）----------
  static List<String> headNormal() => _head();

  // 开心：^ ^ 眼
  static List<String> headHappy() => _head(r7: 'o' 'ww' 'o' 'ww' 'o' 'ww' 'o' 'ww' 'o' 'ww' 'o');

  // 恋爱：爱心眼
  static List<String> headLove() => _head(
        r5: 'o' 'www' 'p' 'w' 'p' 'www' 'p' 'w' 'p' 'ww' 'o',
        r6: 'o' 'www' 'ppp' 'www' 'ppp' 'ww' 'o',
        r7: 'o' 'wwww' 'p' 'wwwww' 'p' 'www' 'o',
      );

  // 平静：闭眼微笑
  static List<String> headCalm() => _head(r6: shut);

  // 难过：掉眼泪 + 撇嘴
  static List<String> headSad() => _head(
        r7: 'o' 'ww' 'b' 'oo' 'wwww' 'oo' 'b' 'ww' 'o',
        r9: 'o' 'wwww' 'o' 'wwww' 'o' 'wwww' 'o',
      );

  // 生气：倒竖眉
  static List<String> headAngry() => _head(
        r5: 'o' 'ww' 'oo' 'wwwwww' 'oo' 'ww' 'o',
        r6: 'o' 'wwww' 'oo' 'ww' 'oo' 'wwww' 'o',
        r7: 'o' 'wwww' 'oo' 'ww' 'oo' 'wwww' 'o',
      );

  // 困倦：闭眼张嘴
  static List<String> headSleepy() => _head(
        r6: shut,
        r9: 'o' 'wwwwww' 'o' 'm' 'wwwwww' 'o',
      );

  /// 根据日记里的心情 emoji 取对应的猫脸
  static List<String> headForMood(String mood) {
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

  // ---------- 坐着的小猫（24 宽 x 18 高 = 2 空 + 16 猫身 + 6 尾巴）----------
  static const _body = [
    h0, h1, h2, h3, h4, h5, eye, eye, nose, mouth, blush, chin, chin, chin, //
    '..' 'o' 'wwwwwwwwww' 'o' '..', // 胸口收窄
    '..' 'o' 'wwwwwwwwww' 'o' '..', //
    '..' 'o' 'ww' 'oooooo' 'ww' 'o' '..', // 两只前爪
    '...' 'oooooooooo' '...', //
  ];

  static const _pad = '......';
  static const _shaft = '.' 'o' 'ww' 'o' '.';

  // 尾巴：上竖
  static const tailUp = [
    _pad, _pad, _pad, _pad, //
    '..' 'oo' '..', //
    _shaft, _shaft, _shaft, _shaft, _shaft, //
    _shaft, _shaft, _shaft, _shaft, _shaft, //
    '..' 'oo' '..', _pad, _pad,
  ];
  // 尾巴：向右甩
  static const tailFlick = [
    _pad, _pad, _pad, _pad, //
    '...' 'ooo', //
    '..' 'o' 'ww' 'o', '..' 'o' 'ww' 'o', //
    _shaft, _shaft, _shaft, _shaft, _shaft, _shaft, _shaft, _shaft, //
    '..' 'oo' '..', _pad, _pad,
  ];

  static List<String> _sit(List<String> tail) => [
        for (var i = 0; i < _body.length; i++) '..${_body[i]}${tail[i]}',
      ];

  static final sitA = _sit(tailUp);
  static final sitB = _sit(tailFlick);

  // ---------- 蜷着睡觉的猫（20 宽 x 9 高）----------
  static const sleep = [
    'ooo' '.......' 'oo' '..' 'oo' '....', // 左上角 z z + 耳尖
    '..' 'o' '......' 'o' 'ww' 'oo' 'ww' 'o' '...',
    'ooo' '.' 'oooooo' 'wwwwww' 'o' '...',
    '..' 'o' 'wwwwww' 'gg' 'wwwwww' 'o' '..',
    '.' 'o' 'wwwwwwwwwww' 'oo' 'www' 'o' '.', // 闭眼
    '.' 'o' 'wwwwwwwwwwwwww' 'p' 'w' 'o' '.', // 鼻子
    '.' 'o' 'wwwwww' 'gg' 'wwwwwwww' 'o' '.',
    '..' 'o' 'wwwwwwwwwwwwww' 'o' '..',
    '...' 'oooooooooooooo' '...',
  ];

  // ---------- 爪印（9 x 9）----------
  static const paw = [
    '.' 'oo' '...' 'oo' '.',
    'o' 'pp' 'o' '.' 'o' 'pp' 'o',
    'o' 'pp' 'o' '.' 'o' 'pp' 'o',
    '.' 'oo' '...' 'oo' '.',
    '...' 'o' '.' 'o' '...',
    '..' 'ooooo' '..',
    '.' 'o' 'ppppp' 'o' '.',
    '.' 'o' 'ppppp' 'o' '.',
    '..' 'ooooo' '..',
  ];

  // ---------- 爱心（7 x 6）----------
  static const heart = [
    '.' 'oo' '.' 'oo' '.',
    'o' 'hh' 'o' 'hh' 'o',
    'o' 'hhhhh' 'o',
    '.' 'o' 'hhh' 'o' '.',
    '..' 'o' 'h' 'o' '..',
    '...' 'o' '...',
  ];

  /// 全部素材（供工具脚本校验 / 导出）
  static Map<String, List<String>> get all => {
        'sitA': sitA,
        'sitB': sitB,
        'sleep': sleep,
        'paw': paw,
        'heart': heart,
        'headNormal': headNormal(),
        'headHappy': headHappy(),
        'headLove': headLove(),
        'headCalm': headCalm(),
        'headSad': headSad(),
        'headAngry': headAngry(),
        'headSleepy': headSleepy(),
        ...DogArt.all,
      };
}

/// 小狗像素素材（男方角色）。与 CatArt 同一网格、同一调色板，方便并排。
/// 造型：奶油黄毛、深棕垂耳、深蓝小围巾。
class DogArt {
  DogArt._();

  // ---------- 狗头（16 宽 x 13 高）----------
  static const d0 = '......' 'oooo' '......'; // 头顶
  static const d1 = '.....' 'oooooo' '.....';
  static const d2 = '...' 'oo' 'wwwwww' 'oo' '...';
  static const d3 = '.' 'o' 'e' 'o' 'wwwwwwww' 'o' 'e' 'o' '.'; // 垂耳起
  static const fur = 'oe' 'wwwwwwwwwwww' 'eo'; // 两侧垂耳
  static const eye = 'oe' 'ww' 'oo' 'wwww' 'oo' 'ww' 'eo';
  static const nose = 'oe' 'wwwww' 'nn' 'wwwww' 'eo'; // 大鼻头
  static const tongue = 'oe' 'wwww' 'o' 'tt' 'o' 'wwww' 'eo'; // 吐舌头
  static const blush = 'oe' 'ww' 'p' 'wwwwww' 'p' 'ww' 'eo';
  static const chin = '.' 'oo' 'o' 'wwwwwwww' 'o' 'oo' '.';
  static const bottom = '...' 'oooooooooo' '...';

  static List<String> _head({
    String r5 = fur,
    String r6 = eye,
    String r7 = eye,
    String r8 = nose,
    String r9 = tongue,
  }) {
    return [d0, d1, d2, d3, fur, r5, r6, r7, r8, r9, blush, chin, bottom];
  }

  static List<String> headNormal() => _head();
  static List<String> headHappy() =>
      _head(r7: 'oe' 'w' 'o' 'ww' 'o' 'ww' 'o' 'ww' 'o' 'w' 'eo'); // ^ ^ 眼
  static List<String> headLove() => _head(
        r5: 'oe' 'ww' 'p' 'w' 'p' 'ww' 'p' 'w' 'p' 'ww' 'eo',
        r6: 'oe' 'ww' 'ppp' 'ww' 'ppp' 'ww' 'eo',
        r7: 'oe' 'www' 'p' 'wwww' 'p' 'www' 'eo',
      );
  static List<String> headCalm() => _head(r6: fur);
  static List<String> headSad() => _head(
        r7: 'oe' 'w' 'b' 'oo' 'wwww' 'oo' 'b' 'w' 'eo',
        r9: 'oe' 'www' 'o' 'wwww' 'o' 'www' 'eo',
      );
  static List<String> headAngry() => _head(
        r5: 'oe' 'w' 'oo' 'wwwwww' 'oo' 'w' 'eo',
        r6: 'oe' 'www' 'oo' 'ww' 'oo' 'www' 'eo',
        r7: 'oe' 'www' 'oo' 'ww' 'oo' 'www' 'eo',
      );
  static List<String> headSleepy() => _head(
        r6: fur,
        r9: 'oe' 'wwww' 'o' 'mm' 'o' 'wwww' 'eo',
      );

  static List<String> headForMood(String mood) {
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

  // ---------- 坐着的小狗（24 宽 x 18 高，尾巴同猫的两帧位置）----------
  static const _body = [
    d0, d1, d2, d3, fur, fur, eye, eye, nose, tongue, blush, chin, //
    '..' 'o' 'ssssssssss' 'o' '..', // 围巾
    '..' 'o' 'ss' 'wwwwww' 'ss' 'o' '..', // 围巾结 + 胸口
    '..' 'o' 'wwwwwwwwww' 'o' '..',
    '..' 'o' 'wwwwwwwwww' 'o' '..',
    '..' 'o' 'ww' 'oooooo' 'ww' 'o' '..',
    '...' 'oooooooooo' '...',
  ];

  static List<String> _sit(List<String> tail) => [
        for (var i = 0; i < _body.length; i++) '..${_body[i]}${tail[i]}',
      ];

  static final sitA = _sit(CatArt.tailUp);
  static final sitB = _sit(CatArt.tailFlick);

  // ---------- 趴着睡觉的小狗（20 宽 x 9 高）----------
  static const sleep = [
    'ooo' '.......' 'oo' '..' 'oo' '....',
    '..' 'o' '......' 'o' 'ww' 'oo' 'ww' 'o' '...',
    'ooo' '.' 'oooooo' 'wwwwww' 'o' '...',
    '..' 'o' 'eeeeee' 'ww' 'wwwwww' 'o' '..',
    '.' 'o' 'wwwwwwwwwww' 'oo' 'www' 'o' '.',
    '.' 'o' 'wwwwwwwwwwwww' 'nn' 'w' 'o' '.',
    '.' 'o' 'eeeeee' 'ww' 'wwwwwwww' 'o' '.',
    '..' 'o' 'wwwwwwwwwwwwww' 'o' '..',
    '...' 'oooooooooooooo' '...',
  ];

  static Map<String, List<String>> get all => {
        'dogSitA': sitA,
        'dogSitB': sitB,
        'dogSleep': sleep,
        'dogHeadNormal': headNormal(),
        'dogHeadHappy': headHappy(),
        'dogHeadLove': headLove(),
        'dogHeadCalm': headCalm(),
        'dogHeadSad': headSad(),
        'dogHeadAngry': headAngry(),
        'dogHeadSleepy': headSleepy(),
      };
}
