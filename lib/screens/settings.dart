import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../data/currencies.dart';
import '../data/share.dart';
import '../data/store.dart';
import '../i18n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/pickers.dart';
import 'lock.dart';
import 'setup.dart';

/// Settings: businesses, language, dark mode, app lock, backup / restore, data
class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Store.I;
    final b = s.biz!;
    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 130), physics: const BouncingScrollPhysics(), children: [
        FadeSlide(child: Text(tr('Settings'), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: K.ink))),
        const SizedBox(height: 16),
        FadeSlide(
          delay: 60,
          child: Pressable(
            onTap: () => Navigator.push(context, smooth(SetupScreen(edit: b))),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(gradient: K.heroGrad, borderRadius: BorderRadius.circular(24), boxShadow: K.shadow(.18)),
              child: Row(children: [
                Container(
                  width: 54,
                  height: 54,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: const Color(0xFFFCF5EC), borderRadius: BorderRadius.circular(16)),
                  child: Image.asset('assets/images/logo.webp'),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(b.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17)),
                    Text('${b.owner.isEmpty ? tr('Owner') : b.owner} · ${s.cur.flag} ${s.cur.code}',
                        style: TextStyle(color: K.mint.withValues(alpha: .9), fontSize: 12.5)),
                  ]),
                ),
                const Icon(Icons.edit_rounded, color: Colors.white),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 22),
        FadeSlide(delay: 100, child: _section(tr('Business'))),
        FadeSlide(
          delay: 120,
          child: _card([
            _row(Icons.store_mall_directory_rounded, tr('My businesses'), '${s.businesses.length} · ${tr('Switch or add another')}', K.primary,
                () => _businesses(context)),
            _row(Icons.currency_exchange_rounded, tr('Currency'), '${s.cur.flag} ${s.cur.name} (${s.cur.symbol})', K.goldInk, () async {
              final c = await pickCurrency(context, b.currency);
              if (c != null) {
                b.currency = c;
                s.save();
              }
            }),
          ]),
        ),
        const SizedBox(height: 22),
        FadeSlide(delay: 140, child: _section(tr('App'))),
        FadeSlide(
          delay: 160,
          child: _card([
            _row(Icons.translate_rounded, tr('Language'), langName(s.lang), K.teal, () => pickLanguage(context)),
            _switch(Icons.dark_mode_rounded, tr('Dark mode'), tr('Easy on the eyes at night'), const Color(0xFF4B5563), s.dark,
                (v) => s.setDark(v)),
            _switch(Icons.lock_rounded, tr('App lock'), s.pin.isEmpty ? tr('Protect your ledger with a PIN') : tr('PIN is on'), K.give,
                s.pin.isNotEmpty, (v) async {
              if (v) {
                await Navigator.push<bool>(context, smooth(const LockScreen(setMode: true)));
              } else {
                final ok = await confirm(context, tr('Turn off app lock?'), tr('Anyone with your phone can open Kredo.'), ok: tr('Turn off'));
                if (ok) {
                  s.pin = '';
                  s.bio = false;
                  s.save();
                }
              }
            }),
            if (s.pin.isNotEmpty)
              _switch(Icons.fingerprint_rounded, tr('Fingerprint unlock'), tr('Unlock with your fingerprint or face'), K.primary, s.bio,
                  (v) async {
                if (v && !await bioAvailable()) {
                  if (context.mounted) snack(context, tr('Fingerprint is not set up on this phone'));
                  return;
                }
                s.bio = v;
                s.save();
              }),
          ]),
        ),
        const SizedBox(height: 22),
        FadeSlide(delay: 180, child: _section(tr('Backup'))),
        FadeSlide(
          delay: 200,
          child: _card([
            _row(Icons.cloud_upload_rounded, tr('Backup now'), tr('Save the file to Google Drive, WhatsApp or email'), K.primary, () async {
              try {
                await shareBackup();
              } catch (e) {
                if (context.mounted) snack(context, '$e');
              }
            }),
            _row(Icons.settings_backup_restore_rounded, tr('Restore backup'), tr('Replace current data with a backup file'), K.goldInk,
                () => _restore(context)),
          ]),
        ),
        const SizedBox(height: 22),
        FadeSlide(delay: 220, child: _section(tr('Data'))),
        FadeSlide(
          delay: 240,
          child: _card([
            _row(Icons.auto_awesome_rounded, tr('Load demo data'), tr('See the app with sample customers'), K.teal, () async {
              await s.loadDemo();
              if (context.mounted) snack(context, tr('Demo data added'));
            }),
            _row(Icons.delete_sweep_rounded, tr('Clear this business'), tr('Removes every customer, entry and cash record'), K.give,
                () async {
              final ok = await confirm(context, tr('Clear all data?'), tr('This removes every customer, supplier and entry of this business. It cannot be undone.'),
                  ok: tr('Clear'));
              if (ok) {
                await s.clearBusinessData();
                if (context.mounted) snack(context, tr('All data cleared'));
              }
            }),
          ]),
        ),
        const SizedBox(height: 30),
        Center(
          child: Column(children: [
            Image.asset('assets/images/logo.webp', width: 46),
            const SizedBox(height: 6),
            Text('Kredo v2.0', style: TextStyle(color: K.sub, fontWeight: FontWeight.w600)),
            Text('Developed by Israr', style: TextStyle(color: K.muted, fontSize: 12)),
          ]),
        ),
      ]),
    );
  }

  Future<void> _restore(BuildContext context) async {
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.any);
      final path = r?.files.single.path;
      if (path == null) return;
      final text = await File(path).readAsString();
      if (!context.mounted) return;
      final ok = await confirm(context, tr('Restore this backup?'), tr('Your current data will be replaced by the data in the file.'), ok: tr('Restore'));
      if (!ok) return;
      final done = Store.I.importAll(text);
      if (context.mounted) snack(context, done ? tr('Backup restored') : tr('This is not a Kredo backup file'));
    } catch (e) {
      if (context.mounted) snack(context, tr('This is not a Kredo backup file'));
    }
  }

  void _businesses(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => AnimatedBuilder(
        animation: Store.I,
        builder: (_, __) {
          final s = Store.I;
          return SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              sheetHeader(tr('My businesses')),
              for (final b in s.businesses)
                ListTile(
                  onTap: () {
                    s.switchBusiness(b.id);
                    Navigator.pop(c);
                    snack(context, '${tr('Switched to')} ${b.name}');
                  },
                  leading: Avatar(b.name, size: 42),
                  title: Text(b.name, style: TextStyle(fontWeight: FontWeight.w700, color: K.ink)),
                  subtitle: Text('${currencyOf(b.currency).flag} ${b.currency} · ${s.allParties.where((p) => p.bizId == b.id).length} ${tr('parties')}',
                      style: TextStyle(color: K.sub)),
                  trailing: b.id == s.biz?.id
                      ? Icon(Icons.check_circle_rounded, color: K.primary)
                      : IconButton(
                          icon: Icon(Icons.delete_outline_rounded, color: K.muted),
                          onPressed: () async {
                            final ok = await confirm(c, '${tr('Delete')} ${b.name}?', tr('All customers and entries of this business will be removed.'),
                                ok: tr('Delete'));
                            if (ok) s.deleteBusiness(b.id);
                          },
                        ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: BigButton(tr('Add another business'), icon: Icons.add_business_rounded, height: 50, onTap: () {
                  Navigator.pop(c);
                  Navigator.push(context, smooth(const SetupScreen(another: true)));
                }),
              ),
            ]),
          );
        },
      ),
    );
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
        child: Text(t.toUpperCase(), style: TextStyle(color: K.sub, fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
      );

  Widget _card(List<Widget> rows) => Container(
        decoration: BoxDecoration(color: K.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: K.line)),
        child: Column(children: [
          for (var i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1) Divider(height: 1, indent: 68, color: K.line),
          ],
        ]),
      );

  Widget _icon(IconData icon, Color c) => Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(color: c.withValues(alpha: K.dark ? .25 : .12), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: K.dark ? Colors.white : c, size: 21),
      );

  Widget _row(IconData icon, String title, String sub, Color c, VoidCallback onTap) => ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: _icon(icon, c),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: K.ink)),
        subtitle: Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: K.sub, fontSize: 12)),
        trailing: Icon(Icons.chevron_right_rounded, color: K.muted),
      );

  Widget _switch(IconData icon, String title, String sub, Color c, bool value, ValueChanged<bool> onChanged) => ListTile(
        onTap: () => onChanged(!value),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: _icon(icon, c),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: K.ink)),
        subtitle: Text(sub, style: TextStyle(color: K.sub, fontSize: 12)),
        trailing: Switch(value: value, onChanged: onChanged),
      );
}
