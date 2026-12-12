import 'package:flutter/material.dart';
import 'recycle_bin.dart';

/// 设置页：入口放回收站等
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('设置', style: TextStyle(color: Color(0xFF5B4A4F), fontWeight: FontWeight.w700)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF5B4A4F)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('通用', style: TextStyle(fontSize: 13, color: Color(0xFFA28D93), fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF4E4E3)),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.primary),
                  title: const Text('回收站'),
                  trailing: const Icon(Icons.chevron_right, color: Color(0xFFC5B8BB)),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecycleBinPage())),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text('恋爱日记 v1.1', style: TextStyle(fontSize: 12, color: Color(0xFFC5B8BB))),
          ),
        ],
      ),
    );
  }
}
