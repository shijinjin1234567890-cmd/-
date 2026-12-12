import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'db.dart';
import 'diary_mood.dart';

class EntryEditPage extends StatefulWidget {
  final DiaryEntry? entry;
  const EntryEditPage({super.key, this.entry});

  @override
  State<EntryEditPage> createState() => _EntryEditPageState();
}

class _EntryEditPageState extends State<EntryEditPage> {
  late TextEditingController _textCtrl;
  late TextEditingController _locCtrl;
  String _mood = '😊';
  String _visibility = 'couple';
  late DateTime _date;
  List<String> _mediaPaths = [];
  String _location = '';
  bool _saving = false;

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _textCtrl = TextEditingController(text: e?.text ?? '');
    _locCtrl = TextEditingController(text: e?.location ?? '');
    _mood = e?.mood ?? '😊';
    _visibility = (e?.visibility == 'private') ? 'private' : 'couple';
    _date = e != null ? DateTime.parse(e.date) : DateTime.now();
    _location = e?.location ?? '';
    if (e?.media != null && e!.media!.isNotEmpty) {
      _mediaPaths = e.media!.split(',');
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _locCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickMedia() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.photo_library, color: Theme.of(context).colorScheme.primary),
              title: const Text('选择照片'),
              onTap: () => Navigator.pop(ctx, 'image'),
            ),
            ListTile(
              leading: Icon(Icons.videocam, color: Theme.of(context).colorScheme.primary),
              title: const Text('选择视频'),
              onTap: () => Navigator.pop(ctx, 'video'),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    if (choice == 'image') {
      await _pickImages();
    } else if (choice == 'video') {
      try {
        final picked = await _picker.pickVideo(source: ImageSource.gallery);
        if (picked != null && picked.path.isNotEmpty) {
          if (!mounted) return;
          setState(() => _mediaPaths.add(picked.path));
        } else if (mounted) {
          _toast('没选到视频，请重试一次');
        }
      } catch (e) {
        if (mounted) _toast('选择视频失败：可能没给相册权限');
      }
    }
  }

  // 多选照片：pickMultiImage + retrieveLostData 兜底（国产 ROM 会杀 Activity 导致结果丢失）
  Future<void> _pickImages() async {
    try {
      final picked = await _picker.pickMultiImage(imageQuality: 95);
      if (picked.isNotEmpty) {
        if (!mounted) return;
        setState(() => _mediaPaths.addAll(picked.map((p) => p.path)));
        return;
      }
    } catch (_) {
      // 落到下方兜底
    }

    // 兜底 1：尝试用 retrieveLostData 找回被系统杀掉后丢失的选图结果
    try {
      final lost = await _picker.retrieveLostData();
      if (lost.files != null && lost.files!.isNotEmpty) {
        if (!mounted) return;
        setState(() => _mediaPaths.addAll(lost.files!.map((f) => f.path).where((p) => p.isNotEmpty)));
        return;
      }
    } catch (_) {}

    // 兜底 2：仍为空，明确提示
    if (mounted) {
      _toast('没选到照片。请长按第一张图进入多选，或重试一次');
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _save() async {
    if (_textCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('写点什么吧')));
      return;
    }
    setState(() => _saving = true);

    final savedMedia = <String>[];
    Directory? importDir;
    try {
      final existing = widget.entry?.media?.split(',').toSet() ?? <String>{};
      for (final path in List<String>.of(_mediaPaths)) {
        if (existing.contains(path)) {
          savedMedia.add(path);
          continue;
        }
        if (importDir == null) {
          final dir = await getApplicationDocumentsDirectory();
          importDir = await Directory('${dir.path}/media_').createTemp();
        }
        final file = File(path);
        final name = file.uri.pathSegments.last;
        final dot = name.lastIndexOf('.');
        final ext = dot < 0 ? '' : name.substring(dot);
        final copy = await file.copy('${importDir.path}/${savedMedia.length}$ext');
        savedMedia.add(copy.path);
      }
      final dateStr = DateFormat('yyyy-MM-dd').format(_date);
      final now = DateTime.now().toIso8601String();
      final entry = DiaryEntry(
        id: widget.entry?.id,
        text: _textCtrl.text.trim(),
        mood: _mood,
        visibility: _visibility,
        date: dateStr,
        createdAt: widget.entry?.createdAt ?? now,
        media: savedMedia.isEmpty ? null : savedMedia.join(','),
        location: _location.isEmpty ? null : _location,
      );

      if (widget.entry == null) {
        await DB.insertEntry(entry);
      } else {
        await DB.updateEntry(entry);
      }

    } catch (_) {
      // Only this save operation writes into this newly created directory.
      try {
        await importDir?.delete(recursive: true);
      } on FileSystemException {
        // The device may still be out of storage.
      }
      if (mounted) {
        setState(() => _saving = false);
        _toast('保存失败，请检查存储空间或重新选择照片和视频后重试');
      }
      return;
    }

    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(widget.entry == null ? '记录此刻' : '编辑记录', style: const TextStyle(color: Color(0xFF5B4A4F), fontWeight: FontWeight.w700)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Color(0xFF5B4A4F)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 可见性
            const Text('谁可以看', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFA28D93))),
            const SizedBox(height: 8),
            Row(
              children: [
                _visBtn('👫 两人可见', 'couple'),
                _visBtn('🔒 私人', 'private'),
              ],
            ),
            const SizedBox(height: 20),
            // 心情
            const Text('这一天的心情', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFA28D93))),
            const SizedBox(height: 8),
            LayoutBuilder(builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(12);
              final count = ((constraints.maxWidth + 6) / (scale * 2 + 46))
                  .floor().clamp(1, 4);
              final width = (constraints.maxWidth - (count - 1) * 6) / count;
              final accent = Theme.of(context).colorScheme.primary;
              return Wrap(
                spacing: 6,
                runSpacing: 8,
                children: diaryMoods.entries.map((item) {
                  final selected = _mood == item.key;
                  final mood = item.value;
                  return Semantics(
                    button: true,
                    selected: selected,
                    label: mood.label,
                    excludeSemantics: true,
                    onTap: () => setState(() => _mood = item.key),
                    child: GestureDetector(
                      onTap: () => setState(() => _mood = item.key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: width,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: selected ? mood.tint : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected ? accent : const Color(0xFFF4E4E3),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DiaryMoodArt(item.key, width: (width - 10).clamp(1.0, 96.0).toDouble()),
                            const SizedBox(height: 2),
                            Text(mood.label, style: TextStyle(
                              fontSize: 12,
                              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                              color: const Color(0xFF61494E),
                            )),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            }),
            const SizedBox(height: 20),
            // 日期
            const Text('日期', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFA28D93))),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (picked != null) setState(() => _date = picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(border: Border.all(color: const Color(0xFFF4E4E3)), borderRadius: BorderRadius.circular(14), color: Colors.white),
                child: Text(DateFormat('yyyy-MM-dd').format(_date), style: const TextStyle(fontSize: 15)),
              ),
            ),
            const SizedBox(height: 20),
            // 内容
            const Text('想对你说的话…', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFA28D93))),
            const SizedBox(height: 8),
            TextField(
              controller: _textCtrl,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: diaryMoods[_mood]?.hint ?? '今天想记下什么？',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFF4E4E3))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFF4E4E3))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Theme.of(context).colorScheme.primary)),
              ),
            ),
            const SizedBox(height: 20),
            // 位置
            const Text('我们的位置', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFA28D93))),
            const SizedBox(height: 8),
            TextField(
              controller: _locCtrl,
              onChanged: (v) => _location = v,
              decoration: InputDecoration(
                hintText: '手动填一个位置（可选）',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFF4E4E3))),
              ),
            ),
            const SizedBox(height: 20),
            // 照片
            const Text('照片', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFA28D93))),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: [
                ..._mediaPaths.map((p) => Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: _isVideo(p)
                          ? Container(
                              width: 80, height: 80, color: Theme.of(context).scaffoldBackgroundColor,
                              child: const Icon(Icons.play_circle_fill, color: Colors.white, size: 40),
                            )
                          : Image.file(File(p), width: 80, height: 80, fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: 4, right: 4,
                      child: GestureDetector(
                        onTap: () => setState(() => _mediaPaths.remove(p)),
                        child: Container(
                          width: 22, height: 22,
                          decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                          child: const Icon(Icons.close, size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                )),
                GestureDetector(
                  onTap: _pickMedia,
                  child: Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2, style: BorderStyle.solid), borderRadius: BorderRadius.circular(14)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add, color: Theme.of(context).colorScheme.primary),
                        Text('添加', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            // 保存按钮
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: Text(_saving ? '保存中…' : '保存', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isVideo(String path) {
    final ext = path.split('.').last.toLowerCase();
    return const ['mp4', 'mov', 'avi', 'mkv', 'webm', '3gp', 'm4v'].contains(ext);
  }

  Widget _visBtn(String label, String val) {
    final active = _visibility == val;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 6),
        child: GestureDetector(
          onTap: () => setState(() => _visibility = val),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? Theme.of(context).scaffoldBackgroundColor : Colors.white,
              border: Border.all(color: active ? Theme.of(context).colorScheme.primary : const Color(0xFFF4E4E3)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: active ? Theme.of(context).colorScheme.primary : const Color(0xFFA28D93))),
          ),
        ),
      ),
    );
  }
}
