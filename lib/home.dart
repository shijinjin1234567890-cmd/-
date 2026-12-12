import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';
import 'db.dart';
import 'diary_mood.dart';
import 'daily_scene.dart';
import 'entry_edit.dart';
import 'settings.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.scene, required this.random, required this.onSceneChanged});
  final DailyScene scene;
  final bool random;
  final ValueChanged<DailyScene?> onSceneChanged;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<DiaryEntry> _entries = [];
  String? _togetherDate;
  int _tab = 0; // 0 时间线, 1 日历
  int _visFilter = 0; // 0 全部, 1 两人可见, 2 私人
  DateTime _calMonth = DateTime.now();
  bool _loading = true;
  int _tlIndex = 0; // 时间线当前页（第几天，0=最新）
  final PageController _tlController = PageController();
  double _calZoom = 1.0; // 日历格子缩放（改变格子大小）
  double _zoomStart = 1.0; // 捏合起始缩放值
  // 双指缩放追踪
  final Map<int, Offset> _activePointers = {};
  double _lastPinchDistance = 0;
  // 双击复位追踪
  DateTime? _lastTapTime;
  Offset? _lastTapPos;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tlController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final entries = await DB.getEntries();
    final together = await DB.getSetting('together_date');
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _togetherDate = together;
      _loading = false;
    });
  }

  List<DiaryEntry> get _filtered {
    if (_visFilter == 1) return _entries.where((e) => e.visibility != 'private').toList();
    if (_visFilter == 2) return _entries.where((e) => e.visibility == 'private').toList();
    return _entries;
  }

  String _daysTogether() {
    if (_togetherDate == null) return '--';
    final d = DateTime.parse(_togetherDate!);
    return DateTime.now().difference(d).inDays.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: _tab == 0 ? _buildTimeline() : _buildCalendar(),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const EntryEditPage()));
          _load();
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('写日记'),
      ),
    );
  }

  Widget _buildHeader() {
    final ink = widget.scene.ink;
    final headerHeight = (MediaQuery.sizeOf(context).height * .21).clamp(80.0, 192.0);
    void selectScene() => chooseScene(context, widget.scene, widget.random, widget.onSceneChanged);
    return ColoredBox(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.only(left: 18, right: 6),
            child: Row(children: [
              const Expanded(child: Text('恋爱日记', style: TextStyle(
                color: Color(0xFF594236), fontWeight: FontWeight.w800, fontSize: 21))),
              IconButton(tooltip: '切换主题', icon: Icon(Icons.palette_outlined, color: ink), onPressed: selectScene),
              IconButton(tooltip: '设置', icon: const Icon(Icons.settings_outlined, color: Color(0xFF694F43)),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage()))),
            ]),
          ),
          InkWell(
            onTap: _setTogetherDate,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text.rich(TextSpan(children: [
                if (_togetherDate == null)
                  const TextSpan(text: '设置纪念日 ✎')
                else ...[
                  const TextSpan(text: '在一起  '),
                  TextSpan(text: _daysTogether(), style: TextStyle(color: ink, fontSize: 26, fontWeight: FontWeight.bold)),
                  const TextSpan(text: '  天  ✎'),
                ],
              ]), style: const TextStyle(color: Color(0xFF694F43), fontSize: 16)),
            ),
          ),
          Semantics(
            button: true, label: '${widget.scene.label}，更换主题',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque, onTap: selectScene,
              child: SizedBox(height: headerHeight, width: double.infinity, child: SceneArt(widget.scene)),
            ),
          ),
          Row(children: [_tabBtn('时间线', 0), _tabBtn('日历', 1)]),
        ]),
      ),
    );
  }

  Widget _tabBtn(String label, int index) {
    final active = _tab == index;
    return Expanded(child: InkWell(
      onTap: () => setState(() => _tab = index),
      child: Column(children: [
        Padding(padding: const EdgeInsets.symmetric(vertical: 9),
          child: Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600,
            color: active ? widget.scene.ink : const Color(0xFF86736B)))),
        Container(height: 3, width: 54, color: active ? widget.scene.ink : Colors.transparent),
      ]),
    ));
  }

  Widget _buildTimeline() {
    final list = _filtered;

    // 计算连续日期范围：从有记录的最早一天到最新（今天）
    final dates = _timelineDates(list);

    return Column(
      children: [
        // 可见性筛选
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              _visChip('全部', 0),
              _visChip('👫 两人可见', 1),
              _visChip('🔒 私人', 2),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          const Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('💌', style: TextStyle(fontSize: 48)),
                  SizedBox(height: 10),
                  Text('还没有记录，点下面的按钮写下第一篇吧', style: TextStyle(color: Color(0xFFA28D93))),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: _buildTimelinePages(list, dates),
          ),
      ],
    );
  }

  // 生成连续日期列表：从最早有记录日 到 今天
  List<String> _timelineDates(List<DiaryEntry> list) {
    final dates = <String>[];
    if (list.isEmpty) return dates;
    DateTime earliest = DateTime.now();
    for (final e in list) {
      try {
        final d = DateTime.parse(e.date);
        if (d.isBefore(earliest)) earliest = d;
      } catch (_) {}
    }
    final today = DateTime.now();
    final todayStr = _fmtDate(today);
    // 从最早到今天的每一天，升序
    var cur = DateTime(earliest.year, earliest.month, earliest.day);
    final end = DateTime(today.year, today.month, today.day);
    while (!cur.isAfter(end)) {
      dates.add(_fmtDate(cur));
      cur = cur.add(const Duration(days: 1));
    }
    // 新→旧：倒序（最新=今天在索引0）
    final reversed = dates.reversed.toList();
    // 校准初始页：默认停在今天（索引0）
    return reversed;
  }

  String _fmtDate(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Widget _buildTimelinePages(List<DiaryEntry> list, List<String> dates) {
    // 按日期建立 日记 映射
    final byDate = <String, List<DiaryEntry>>{};
    for (final e in list) {
      byDate.putIfAbsent(e.date, () => []).add(e);
    }

    // 日期导航：显示当前页日期 + 左右箭头
    final currentDate = dates.isNotEmpty ? dates[_tlIndex.clamp(0, dates.length - 1)] : '';

    return Column(
      children: [
        // 顶部日期导航条
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: _tlIndex < dates.length - 1 ? () => _goToDay(_tlIndex + 1) : null,
                icon: Icon(Icons.chevron_left, color: Theme.of(context).colorScheme.primary),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_dayHeaderText(currentDate), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF5B4A4F))),
                  if (_tlIndex != 0)
                    TextButton(
                      onPressed: () => _goToDay(0),
                      child: Text('今天', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                ],
              ),
              IconButton(
                onPressed: _tlIndex > 0 ? () => _goToDay(_tlIndex - 1) : null,
                icon: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.primary),
              ),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _tlController,
            onPageChanged: (i) => setState(() => _tlIndex = i),
            itemCount: dates.length,
            itemBuilder: (ctx, i) {
              final date = dates[i];
              final entries = byDate[date] ?? <DiaryEntry>[];
              return _dayPage(date, entries);
            },
          ),
        ),
      ],
    );
  }

  void _goToDay(int index) {
    if (_tlController.hasClients) {
      _tlController.animateToPage(index, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  // 日期导航文字：如 "9 · 12月 · 周三"
  String _dayHeaderText(String date) {
    String weekday = '';
    try {
      final d = DateTime.parse(date);
      const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
      weekday = names[d.weekday - 1];
    } catch (_) {}
    final parts = date.split('-');
    final dayNum = parts.length == 3 ? int.tryParse(parts[2])?.toString() ?? parts[2] : '';
    final monthNum = parts.length >= 2 ? int.tryParse(parts[1])?.toString() ?? parts[1] : '';
    return '$dayNum · $monthNum月 · $weekday';
  }

  // 某一天的一页：大日期标题 + 当天日记（可上下滚）
  Widget _dayPage(String date, List<DiaryEntry> entries) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        _dayHeader(date),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Column(
              children: const [
                Text('🌙', style: TextStyle(fontSize: 40)),
                SizedBox(height: 10),
                Text('这一天还没有记录', style: TextStyle(color: Color(0xFFA28D93))),
              ],
            ),
          )
        else
          ...entries.map((e) => _entryCard(e, showDate: false)),
      ],
    );
  }

  // 日期分组标题：大日期 + 星期
  Widget _dayHeader(String date) {
    String weekday = '';
    try {
      final d = DateTime.parse(date);
      const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
      weekday = names[d.weekday - 1];
    } catch (_) {}
    final parts = date.split('-');
    final dayNum = parts.length == 3 ? int.tryParse(parts[2])?.toString() ?? parts[2] : '';
    final monthNum = parts.length >= 2 ? int.tryParse(parts[1])?.toString() ?? parts[1] : '';
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            dayNum,
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: Color(0xFF4F4146), height: 1),
          ),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '$monthNum月 · $weekday',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFA28D93)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _visChip(String label, int v) {
    final active = _visFilter == v;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _visFilter = v),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: active ? Theme.of(context).scaffoldBackgroundColor : Colors.white,
            border: Border.all(color: active ? Theme.of(context).colorScheme.primary : const Color(0xFFF4E4E3)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: active ? Theme.of(context).colorScheme.primary : const Color(0xFFA28D93))),
        ),
      ),
    );
  }

  Widget _entryCard(DiaryEntry e, {bool showDate = true}) {
    final hasMedia = e.media != null && e.media!.isNotEmpty;
    final mediaList = hasMedia ? e.media!.split(',') : <String>[];
    final day = _dayOfMonth(e.date);

    // 有照片：照片铺满整卡
    if (hasMedia && File(mediaList.first).existsSync()) {
      return GestureDetector(
        onTap: () => _showEntry(e),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          height: 220,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [BoxShadow(color: Color(0x14E8809B), blurRadius: 10, offset: Offset(0, 2))],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 照片：纯显示，不包 InteractiveViewer（避免拦截点击，缩放交给全屏查看器）
              Image.file(
                File(mediaList.first),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(color: Theme.of(context).scaffoldBackgroundColor, child: Icon(Icons.image, size: 40)),
              ),
              // 底部渐隐遮罩，保证心情看得清
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0x66000000)],
                  ),
                ),
              ),
              // 右下角：半透明大日期（仅当不分组、需卡片自带日期时显示）
              if (showDate)
                Positioned(
                  right: 16,
                  bottom: 10,
                  child: Text(
                    day,
                    style: TextStyle(
                      fontSize: 84,
                      fontWeight: FontWeight.w800,
                      color: Colors.white.withValues(alpha: 0.55),
                      height: 1,
                      shadows: const [Shadow(color: Colors.black26, blurRadius: 8)],
                    ),
                  ),
                ),
              // 右上角：心情 + 可见性
              Positioned(
                top: 12,
                right: 12,
                child: Row(children: [
                  DiaryMoodArt(e.mood),
                  const SizedBox(width: 6),
                  _visBadge(e.visibility),
                ]),
              ),
              // 左下角：正文预览（照片卡片上叠一行文字）
              if (e.text.trim().isNotEmpty)
                Positioned(
                  left: 14,
                  bottom: 12,
                  right: 60,
                  child: Text(
                    e.text.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w500, shadows: [Shadow(color: Colors.black45, blurRadius: 6)]),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // 无照片：纯文字卡片
    return GestureDetector(
      onTap: () => _showEntry(e),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF4E4E3)),
          boxShadow: const [BoxShadow(color: Color(0x14E8809B), blurRadius: 10, offset: Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showDate)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(e.date, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
                  Row(children: [
                    DiaryMoodArt(e.mood),
                    const SizedBox(width: 6),
                    _visBadge(e.visibility),
                  ]),
                ],
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  DiaryMoodArt(e.mood),
                  _visBadge(e.visibility),
                ],
              ),
            const SizedBox(height: 8),
            Text(e.text, style: const TextStyle(fontSize: 14.5, color: Color(0xFF4F4146), height: 1.5)),
            if (e.location != null && e.location!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('📍 ${e.location}', style: const TextStyle(fontSize: 12, color: Color(0xFFB37A3A))),
              ),
          ],
        ),
      ),
    );
  }

  // 从 yyyy-MM-dd 取「日」，去掉前导 0，没有则返回空
  String _dayOfMonth(String date) {
    final parts = date.split('-');
    if (parts.length != 3) return '';
    return int.tryParse(parts[2])?.toString() ?? parts[2];
  }

  // 把 ISO 时间串格式化为 "2026年12月9日 23:30"
  String _formatTime(String iso) {
    try {
      final d = DateTime.parse(iso);
      final h = d.hour.toString().padLeft(2, '0');
      final m = d.minute.toString().padLeft(2, '0');
      return '${d.year}年${d.month}月${d.day}日 $h:$m';
    } catch (_) {
      return iso;
    }
  }

  Widget _visBadge(String vis) {
    String label;
    Color bg;
    Color fg;
    if (vis == 'private') {
      label = '私人'; bg = const Color(0xFFF0F0F0); fg = const Color(0xFF8A8A8A);
    } else {
      // couple 和旧数据的 public 都归为「两人可见」
      label = '两人可见'; bg = const Color(0xFFFDF3E4); fg = const Color(0xFFB37A3A);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: fg)),
    );
  }

  void _showEntry(DiaryEntry e) {
    final mediaList = (e.media != null && e.media!.isNotEmpty) ? e.media!.split(',') : <String>[];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.all(20),
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          children: [
            Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: const Color(0xFFEAD8DA), borderRadius: BorderRadius.circular(3)))),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(e.date, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  DiaryMoodArt(e.mood, width: 64),
                ]),
                _visBadge(e.visibility),
              ],
            ),
            // 具体上传时间
            if (e.createdAt.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('🕒 记录于 ${_formatTime(e.createdAt)}', style: const TextStyle(fontSize: 12, color: Color(0xFFA28D93))),
              ),
            const SizedBox(height: 12),
            // 照片在上：可点开全屏缩放
            if (mediaList.isNotEmpty && File(mediaList.first).existsSync())
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    _openAlbum(e);
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: _isVideoPath(mediaList.first)
                        ? Container(
                            height: 220,
                            width: double.infinity,
                            color: const Color(0xFF3A2A2E),
                            child: const Center(
                              child: Icon(Icons.play_circle_fill, color: Colors.white70, size: 64),
                            ),
                          )
                        : Image.file(
                            File(mediaList.first),
                            width: double.infinity,
                            height: 220,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              height: 220,
                              color: Theme.of(context).scaffoldBackgroundColor,
                              child: const Icon(Icons.image),
                            ),
                          ),
                  ),
                ),
              ),
            // 文字在下
            Text(e.text, style: const TextStyle(fontSize: 16, height: 1.6)),
            if (e.location != null && e.location!.isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 8), child: Text('📍 ${e.location}', style: const TextStyle(color: Color(0xFFB37A3A)))),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => EntryEditPage(entry: e))).then((_) => _load());
                    },
                    child: const Text('编辑'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (dctx) => AlertDialog(
                          title: const Text('删除这条记录？'),
                          content: const Text('删除后会进入回收站，可随时恢复。'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dctx, false), child: const Text('取消')),
                            TextButton(onPressed: () => Navigator.pop(dctx, true), child: const Text('删除', style: TextStyle(color: Colors.red))),
                          ],
                        ),
                      );
                      if (ok != true) return;
                      await DB.deleteEntry(e.id!);
                      if (ctx.mounted) Navigator.pop(ctx);
                      _load();
                    },
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('删除'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendar() {
    final year = _calMonth.year;
    final month = _calMonth.month;
    final firstDay = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leadingEmpty = firstDay.weekday % 7;

    final entriesByDate = <String, List<DiaryEntry>>{};
    for (final e in _entries) {
      entriesByDate.putIfAbsent(e.date, () => []).add(e);
    }

    final dayFont = (14 * _calZoom).clamp(10.0, 30.0);
    final dotSize = (5 * _calZoom).clamp(3.0, 10.0);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => setState(() => _calMonth = DateTime(year, month - 1)),
                icon: Icon(Icons.chevron_left, color: Theme.of(context).colorScheme.primary),
              ),
              Text('${year}年${month}月', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              // 一键回到今天
              if (year != DateTime.now().year || month != DateTime.now().month)
                TextButton(
                  onPressed: () => setState(() {
                    _calMonth = DateTime.now();
                    _calZoom = 1.0;
                  }),
                  child: Text('今天', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
                )
              else
                TextButton(
                  onPressed: () => setState(() => _calZoom = 1.0),
                  child: const Text('复位', style: TextStyle(color: Color(0xFFC5B8BB), fontSize: 12)),
                ),
              IconButton(
                onPressed: () => setState(() => _calMonth = DateTime(year, month + 1)),
                icon: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.primary),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: ['日', '一', '二', '三', '四', '五', '六']
                .map((w) => Expanded(
                      child: Center(child: Text(w, style: const TextStyle(fontSize: 12, color: Color(0xFFA28D93)))),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Listener(
            onPointerDown: (e) {
              _activePointers[e.pointer] = e.position;
              if (_activePointers.length == 2) {
                _lastPinchDistance = _pinchDistance();
              }
              // 双击复位缩放
              if (_activePointers.length == 1) {
                final now = DateTime.now();
                final isDoubleTap = _lastTapTime != null &&
                    now.difference(_lastTapTime!) < const Duration(milliseconds: 300) &&
                    _lastTapPos != null &&
                    (e.position - _lastTapPos!).distance < 40;
                if (isDoubleTap) {
                  setState(() => _calZoom = 1.0);
                  _lastTapTime = null;
                  _lastTapPos = null;
                } else {
                  _lastTapTime = now;
                  _lastTapPos = e.position;
                }
              }
            },
            onPointerMove: (e) {
              if (_activePointers.containsKey(e.pointer)) {
                _activePointers[e.pointer] = e.position;
              }
              if (_activePointers.length >= 2) {
                final d = _pinchDistance();
                if (_lastPinchDistance > 0 && d > 0) {
                  final ratio = d / _lastPinchDistance;
                  setState(() => _calZoom = (_calZoom * ratio).clamp(0.6, 2.2));
                  _lastPinchDistance = d;
                }
              }
            },
            onPointerUp: (e) {
              _activePointers.remove(e.pointer);
              if (_activePointers.length < 2) _lastPinchDistance = 0;
            },
            onPointerCancel: (e) {
              _activePointers.remove(e.pointer);
              if (_activePointers.length < 2) _lastPinchDistance = 0;
            },
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 0.9 / _calZoom,
              ),
              itemCount: leadingEmpty + daysInMonth,
              itemBuilder: (ctx, i) {
                if (i < leadingEmpty) return const SizedBox();
                final day = i - leadingEmpty + 1;
                final dateStr = '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
                final hasEntry = entriesByDate.containsKey(dateStr);
                final isToday = dateStr == DateFormat('yyyy-MM-dd').format(DateTime.now());
                final photo = _firstPhotoOfDay(entriesByDate[dateStr]);
                return GestureDetector(
                  onTap: hasEntry ? () => _showDayList(dateStr, entriesByDate[dateStr]!) : null,
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: hasEntry ? Theme.of(context).scaffoldBackgroundColor : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isToday ? Theme.of(context).colorScheme.primary : Colors.transparent),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // 有照片：照片缩略图铺满，日期数字叠在左上角
                        if (photo != null)
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(File(photo), fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(color: Theme.of(context).scaffoldBackgroundColor),
                              ),
                            ),
                          ),
                        // 日期数字
                        Positioned(
                          top: photo != null ? 3 : null,
                          left: photo != null ? 5 : null,
                          child: Text(day.toString(),
                              style: TextStyle(
                                  fontSize: photo != null ? (dayFont * 0.85).clamp(9.0, 22.0) : dayFont,
                                  fontWeight: isToday ? FontWeight.w800 : FontWeight.w400,
                                  color: photo != null
                                      ? Colors.white
                                      : (isToday ? Theme.of(context).colorScheme.primary : const Color(0xFF5B4A4F)),
                                  shadows: photo != null ? const [Shadow(color: Colors.black45, blurRadius: 4)] : null)),
                        ),
                        // 无照片但有记录：底部红点
                        if (hasEntry && photo == null)
                          Positioned(
                            bottom: 6,
                            child: Container(width: dotSize, height: dotSize, decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle)),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // 计算当前双指之间的距离
  double _pinchDistance() {
    if (_activePointers.length < 2) return 0;
    final positions = _activePointers.values.toList();
    return (positions[0] - positions[1]).distance;
  }

  // 取某一天的第一张存在且非视频的照片路径，没有返回 null
  String? _firstPhotoOfDay(List<DiaryEntry>? list) {
    if (list == null) return null;
    for (final e in list) {
      if (e.media == null || e.media!.isEmpty) continue;
      for (final p in e.media!.split(',')) {
        final path = p.trim();
        if (path.isEmpty) continue;
        if (_isVideoPath(path)) continue;
        if (File(path).existsSync()) return path;
      }
    }
    return null;
  }

  void _showDayList(String date, List<DiaryEntry> list) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          children: [
            Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: const Color(0xFFEAD8DA), borderRadius: BorderRadius.circular(3)))),
            const SizedBox(height: 16),
            Text(date, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ...list.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    onTap: () { Navigator.pop(ctx); _showEntry(e); },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(border: Border.all(color: const Color(0xFFF4E4E3)), borderRadius: BorderRadius.circular(14)),
                      child: Row(children: [
                        DiaryMoodArt(e.mood),
                        const SizedBox(width: 8),
                        Expanded(child: Text(e.text, style: const TextStyle(fontSize: 14))),
                      ]),
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Future<void> _setTogetherDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _togetherDate != null ? DateTime.parse(_togetherDate!) : now,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) {
      final str = DateFormat('yyyy-MM-dd').format(picked);
      await DB.setSetting('together_date', str);
      if (mounted) setState(() => _togetherDate = str);
    }
  }

  // 判断路径是否为视频
  bool _isVideoPath(String path) {
    final ext = path.split('.').last.toLowerCase();
    return const ['mp4', 'mov', 'avi', 'mkv', 'webm', '3gp', 'm4v'].contains(ext);
  }

  // 收集某一天所有日记的照片（每张带所属日记），供轮播查看
  List<_MediaItem> _dayMedia(DiaryEntry e) {
    final items = <_MediaItem>[];
    for (final entry in _entries) {
      if (entry.date != e.date) continue;
      final ml = (entry.media != null && entry.media!.isNotEmpty) ? entry.media!.split(',') : <String>[];
      for (final p in ml) {
        if (p.trim().isEmpty) continue;
        items.add(_MediaItem(path: p, entry: entry));
      }
    }
    return items;
  }

  // 打开相册轮播查看：左右滑切照片 + 各自双指缩放 + 点一下看文案
  void _openAlbum(DiaryEntry e) {
    final items = _dayMedia(e);
    if (items.isEmpty) return;
    final initialIndex = items.indexWhere((m) => m.path == (e.media!.split(',').first));
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _AlbumViewerPage(items: items, initialIndex: initialIndex < 0 ? 0 : initialIndex),
      ),
    );
  }
}

/// 照片条目：路径 + 所属日记（用于点开显示文案）
class _MediaItem {
  final String path;
  final DiaryEntry entry;
  _MediaItem({required this.path, required this.entry});
}

/// 全屏相册查看页：PageView 左右滑 + 每张 InteractiveViewer 缩放 + 点一下弹文案
class _AlbumViewerPage extends StatefulWidget {
  final List<_MediaItem> items;
  final int initialIndex;
  const _AlbumViewerPage({required this.items, required this.initialIndex});

  @override
  State<_AlbumViewerPage> createState() => _AlbumViewerPageState();
}

class _AlbumViewerPageState extends State<_AlbumViewerPage> {
  late int _index = widget.initialIndex;
  bool _showCaption = false;

  bool _isVideo(String path) {
    final ext = path.split('.').last.toLowerCase();
    return const ['mp4', 'mov', 'avi', 'mkv', 'webm', '3gp', 'm4v'].contains(ext);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.items[_index];
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 左右滑动轮播
          PageView.builder(
            controller: PageController(initialPage: widget.initialIndex),
            onPageChanged: (i) => setState(() { _index = i; _showCaption = false; }),
            itemCount: widget.items.length,
            itemBuilder: (_, i) {
              final m = widget.items[i];
              if (_isVideo(m.path)) {
                return _VideoItem(path: m.path);
              }
              return InteractiveViewer(
                minScale: 1.0,
                maxScale: 5.0,
                child: Center(
                  child: Image.file(File(m.path), fit: BoxFit.contain, width: double.infinity, height: double.infinity),
                ),
              );
            },
          ),
          // 顶部：关闭 + 计数
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 0, right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40, height: 40,
                      decoration: const BoxDecoration(color: Colors.black38, shape: BoxShape.circle),
                      child: const Icon(Icons.close, color: Colors.white, size: 22),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(20)),
                    child: Text('${_index + 1} / ${widget.items.length}', style: const TextStyle(color: Colors.white, fontSize: 13)),
                  ),
                ),
              ],
            ),
          ),
          // 点一下照片查看文案的提示条
          if (!_showCaption)
            Positioned(
              left: 0, right: 0, bottom: 40,
              child: Center(
                child: GestureDetector(
                  onTap: () => setState(() => _showCaption = true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(20)),
                    child: const Text('点一下查看记录', style: TextStyle(color: Colors.white, fontSize: 13)),
                  ),
                ),
              ),
            ),
          // 文案面板（点一下弹出）
          if (_showCaption)
            Positioned(
              left: 0, right: 0, bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).padding.bottom + 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: const Color(0xFFEAD8DA), borderRadius: BorderRadius.circular(3)))),
                    const SizedBox(height: 14),
                    Row(children: [
                      Text(item.entry.date, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
                      const SizedBox(width: 6),
                      DiaryMoodArt(item.entry.mood),
                    ]),
                    const SizedBox(height: 10),
                    Text(item.entry.text, style: const TextStyle(fontSize: 16, height: 1.6)),
                    if (item.entry.location != null && item.entry.location!.isNotEmpty)
                      Padding(padding: const EdgeInsets.only(top: 8), child: Text('📍 ${item.entry.location}', style: const TextStyle(color: Color(0xFFB37A3A)))),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: () => setState(() => _showCaption = false),
                        child: Text('收起', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// （旧的单图全屏查看页已移除，替换为 _AlbumViewerPage 相册轮播查看器）

/// 可播放视频的组件：自动初始化、点击播放/暂停、带进度条
class _VideoItem extends StatefulWidget {
  final String path;
  const _VideoItem({required this.path});

  @override
  State<_VideoItem> createState() => _VideoItemState();
}

class _VideoItemState extends State<_VideoItem> {
  VideoPlayerController? _controller;
  bool _initError = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final c = VideoPlayerController.file(File(widget.path));
      await c.initialize();
      c.setLooping(true);
      if (mounted) setState(() => _controller = c);
    } catch (_) {
      if (mounted) setState(() => _initError = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    if (_initError) {
      return const Center(child: Text('视频无法播放', style: TextStyle(color: Colors.white70)));
    }
    if (c == null || !c.value.isInitialized) {
      return const Center(child: CircularProgressIndicator(color: Colors.white70));
    }
    return GestureDetector(
      onTap: () {
        setState(() {
          c.value.isPlaying ? c.pause() : c.play();
        });
      },
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            AspectRatio(
              aspectRatio: c.value.aspectRatio,
              child: VideoPlayer(c),
            ),
            // 未播放时显示大播放键
            if (!c.value.isPlaying)
              Container(
                width: 70, height: 70,
                decoration: const BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                child: const Icon(Icons.play_arrow, color: Colors.white, size: 48),
              ),
            // 底部进度条
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: VideoProgressIndicator(c, allowScrubbing: true, padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8)),
            ),
          ],
        ),
      ),
    );
  }
}
