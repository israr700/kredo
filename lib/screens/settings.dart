import 'package:flutter/material.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import 'setup.dart';

/// Settings (step 1: business profile, demo data). Lock, backup, languages come in step 4.
class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Store.I,
      builder: (_, __) {
        final s = Store.I;
        return SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 130), children: [
            const FadeSlide(child: Text('Settings', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700))),
            const SizedBox(height: 18),
            FadeSlide(
              delay: 80,
              child: Pressable(
                onTap: () => Navigator.push(context, smooth(const SetupScreen(editing: true))),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(gradient: K.heroGrad, borderRadius: BorderRadius.circular(24), boxShadow: K.shadow(.18)),
                  child: Row(children: [
                    Container(
                      width: 54,
                      height: 54,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: K.cream, borderRadius: BorderRadius.circular(16)),
                      child: Image.asset('assets/images/logo.webp'),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s.business, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17)),
                        Text('${s.owner.isEmpty ? 'Owner' : s.owner} · ${s.cur.flag} ${s.cur.code}',
                            style: TextStyle(color: K.mint.withValues(alpha: .9), fontSize: 12.5)),
                      ]),
                    ),
                    const Icon(Icons.edit_rounded, color: Colors.white),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 22),
            FadeSlide(delay: 140, child: _section('Data')),
            FadeSlide(
              delay: 180,
              child: _card([
                _row(Icons.auto_awesome_rounded, 'Load demo data', 'See the app with sample customers', K.emerald,
                    () async {
                  await s.loadDemo();
                  if (context.mounted) _snack(context, 'Demo data added');
                }),
                _row(Icons.delete_sweep_rounded, 'Clear all data', 'Removes every customer and entry', K.give, () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: const Text('Clear all data?'),
                      content: const Text('This removes every customer, supplier and entry. It cannot be undone.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                        TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Clear', style: TextStyle(color: K.give))),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await s.clearAll();
                    if (context.mounted) _snack(context, 'All data cleared');
                  }
                }),
              ]),
            ),
            const SizedBox(height: 22),
            FadeSlide(delay: 220, child: _section('Coming next')),
            FadeSlide(
              delay: 260,
              child: _card([
                _row(Icons.lock_rounded, 'App lock', 'PIN and fingerprint', K.muted, null),
                _row(Icons.cloud_upload_rounded, 'Backup & restore', 'Export and import your ledger', K.muted, null),
                _row(Icons.translate_rounded, 'Language', 'English, اردو, العربية, हिन्दी, Español', K.muted, null),
                _row(Icons.dark_mode_rounded, 'Dark mode', 'Easy on the eyes at night', K.muted, null),
              ]),
            ),
            const SizedBox(height: 30),
            const Center(child: Text('Kredo v1.0 · Developed by Israr', style: TextStyle(color: K.muted, fontSize: 12))),
          ]),
        );
      },
    );
  }

  void _snack(BuildContext c, String t) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(t.toUpperCase(), style: const TextStyle(color: K.sub, fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
      );

  Widget _card(List<Widget> rows) => Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: K.line)),
        child: Column(children: [
          for (var i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1) const Divider(height: 1, indent: 68, color: K.line),
          ],
        ]),
      );

  Widget _row(IconData icon, String title, String sub, Color c, VoidCallback? onTap) => ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: c, size: 21),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(sub, style: const TextStyle(color: K.sub, fontSize: 12)),
        trailing: onTap == null
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: K.goldSoft, borderRadius: BorderRadius.circular(8)),
                child: const Text('SOON', style: TextStyle(color: Color(0xFF8A5A00), fontSize: 10, fontWeight: FontWeight.w700)),
              )
            : const Icon(Icons.chevron_right_rounded, color: K.muted),
      );
}
