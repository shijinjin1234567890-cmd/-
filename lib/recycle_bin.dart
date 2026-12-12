import 'dart:io';
import 'package:flutter/material.dart';
import 'db.dart';
import 'diary_mood.dart';

/// 回收站：列出已删除的日记，可恢复 / 彻底删除
class RecycleBinPage extends StatefulWidget {
  const RecycleBinPage({super.key});

  @override
  State<RecycleBinPage> createState() => _RecycleBinPageState();
}

class _RecycleBinPageState extends State<RecycleBinPage> {
  List<DiaryEntry> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await DB.getDeletedEntries();
    if (mounted) setState(() { _items = list; _loading = false; });
  }

  Future<void> _restore(DiaryEntry e) async {
    await DB.restoreEntry(e.id!);
    _toast('已恢复');
    _load();
  }

  Future<void> _purge(DiaryEntry e) async {
    // 彻底删除前，清理媒体文件
    if (e.media != null && e.media!.isNotEmpty) {
      for (final p in e.media!.split(',')) {
        try {
          final f = File(p.trim());
          if (f.existsSync()) f.deleteSync();
        } catch (_) {}
      }
    }
    await DB.purgeEntry(e.id!);
    _toast('已彻底删除');
    _load();
  }

  Future<void> _confirmPurge(DiaryEntry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('彻底删除'),
        content: const Text('彻底删除后无法恢复，确定吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('彻底删除', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok == true) await _purge(e);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('回收站', style: TextStyle(color: Color(0xFF5B4A4F), fontWeight: FontWeight.w700)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF5B4A4F)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('🗑️', style: TextStyle(fontSize: 48)),
                      SizedBox(height: 12),
                      Text('回收站是空的', style: TextStyle(color: Color(0xFFA28D93))),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  itemBuilder: (ctx, i) {
                    final e = _items[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF4E4E3)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(e.date, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
                                    DiaryMoodArt(e.mood, width: 40),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  e.text,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14, color: Color(0xFF4F4146)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => _restore(e),
                            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.primary),
                            child: const Text('恢复'),
                          ),
                          TextButton(
                            onPressed: () => _confirmPurge(e),
                            style: TextButton.styleFrom(foregroundColor: Colors.red),
                            child: const Text('彻底删除'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
