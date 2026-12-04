import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../data/share.dart';
import '../data/store.dart';
import '../i18n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import 'entry_form.dart';
import 'party_form.dart';

/// One customer's / supplier's khaata: balance, actions and every entry with a running balance
class PartyScreen extends StatelessWidget {
  final Party party;
  const PartyScreen({super.key, required this.party});

  Future<void> _menu(BuildContext context, String v) async {
    final s = Store.I;
    if (v == 'edit') {
      Navigator.push(context, smooth(PartyForm(edit: party)));
    } else if (v == 'delete') {
      final ok = await confirm(context, '${tr('Delete')} ${party.name}?', tr('This removes this person and all their entries. It cannot be undone.'),
          ok: tr('Delete'));
      if (ok && context.mounted) {
        Navigator.pop(context);
        s.deleteParty(party);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Store.I,
      builder: (context, _) {
        final s = Store.I;
        if (s.party(party.id) == null) return Scaffold(backgroundColor: K.bg);
        final es = s.entriesOf(party.id);
        final bal = s.balanceOf(party.id);
        // running balance for each entry (oldest → newest), shown newest first
        final running = <String, double>{};
        var r = 0.0;
        for (final e in es) {
          r += e.signed;
          running[e.id] = r;
        }
        final shown = es.reversed.toList();
        final top = MediaQuery.of(context).padding.top;
        return Scaffold(
          body: Column(children: [
            // ── header ──
            Container(
              padding: EdgeInsets.fromLTRB(8, top + 6, 8, 18),
              decoration: const BoxDecoration(
                gradient: K.heroGrad,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
              ),
              child: Column(children: [
                Row(children: [
                  IconButton(onPressed: () => Navigator.pop(context), icon: const BackButtonIcon(), color: Colors.white),
                  Hero(tag: 'av${party.id}', child: Avatar(party.name, size: 44)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(party.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
                      Text(
                        '${party.type == PartyType.customer ? tr('Customer') : tr('Supplier')}${party.phone.isEmpty ? '' : ' · ${party.phone}'}',
                        style: TextStyle(color: K.mint.withValues(alpha: .9), fontSize: 12),
                      ),
                    ]),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    onSelected: (v) => _menu(context, v),
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'edit', child: Text(tr('Edit details'))),
                      PopupMenuItem(value: 'delete', child: Text(tr('Delete'), style: const TextStyle(color: K.give))),
                    ],
                  ),
                ]),
                const SizedBox(height: 14),
                FadeSlide(
                  from: const Offset(0, .2),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(22)),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(
                            bal > 0 ? tr('You will get') : (bal < 0 ? tr('You will give') : tr('Settled')),
                            style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 12.5),
                          ),
                          CountUp(
                            value: bal.abs(),
                            format: (v) => s.money(v),
                            style: TextStyle(
                              color: bal > 0 ? const Color(0xFF7CF0C4) : (bal < 0 ? const Color(0xFFFFB0B2) : Colors.white),
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ]),
                      ),
                      Icon(bal >= 0 ? Icons.south_west_rounded : Icons.north_east_rounded, color: Colors.white54, size: 30),
                    ]),
                  ),
                ),
                const SizedBox(height: 14),
                FadeSlide(
                  delay: 100,
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    _action(Icons.chat_rounded, 'WhatsApp', () => remindWhatsApp(party)),
                    _action(Icons.sms_rounded, tr('SMS'), () => remindSms(party)),
                    _action(Icons.call_rounded, tr('Call'), () async {
                      if (party.phone.isEmpty || !await callParty(party)) {
                        if (context.mounted) snack(context, tr('Add a phone number first'));
                      }
                    }),
                    _action(Icons.picture_as_pdf_rounded, tr('Statement'), () async {
                      snack(context, tr('Creating PDF…'));
                      await sharePartyStatement(party);
                    }),
                  ]),
                ),
              ]),
            ),
            // ── entries ──
            Expanded(
              child: shown.isEmpty
                  ? SingleChildScrollView(
                      child: EmptyState(
                        image: 'assets/images/empty_entries.webp',
                        title: tr('No entries yet'),
                        text: tr('Add what you gave or got using the buttons below.'),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                      itemCount: shown.length,
                      itemBuilder: (_, i) {
                        final e = shown[i];
                        final newDay = i == 0 || !_sameDay(shown[i - 1].date, e.date);
                        return FadeSlide(
                          key: ValueKey(e.id),
                          delay: 30 * (i < 12 ? i : 12),
                          from: const Offset(0, .2),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            if (newDay)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
                                child: Text(_dayLabel(e.date), style: TextStyle(color: K.muted, fontSize: 12, fontWeight: FontWeight.w600)),
                              ),
                            EntryTile(entry: e, running: running[e.id] ?? 0, party: party),
                          ]),
                        );
                      },
                    ),
            ),
            // ── gave / got buttons ──
            Container(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
              decoration: BoxDecoration(color: K.card, boxShadow: K.shadow(.08)),
              child: Row(children: [
                Expanded(
                  child: BigButton(tr('You gave'),
                      icon: Icons.north_east_rounded,
                      gradient: K.giveGrad,
                      onTap: () => Navigator.push(context, smooth(EntryForm(party: party, gave: true)))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: BigButton(tr('You got'),
                      icon: Icons.south_west_rounded,
                      gradient: K.getGrad,
                      onTap: () => Navigator.push(context, smooth(EntryForm(party: party, gave: false)))),
                ),
              ]),
            ),
          ]),
        );
      },
    );
  }

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  static String _dayLabel(DateTime d) {
    final now = DateTime.now();
    if (_sameDay(d, now)) return tr('Today');
    if (_sameDay(d, now.subtract(const Duration(days: 1)))) return tr('Yesterday');
    return DateFormat('EEEE, d MMM yyyy').format(d);
  }

  Widget _action(IconData icon, String label, VoidCallback onTap) => Pressable(
        onTap: onTap,
        child: Column(children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: .2)),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 5),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w500)),
        ]),
      );
}

/// One entry in the ledger
class EntryTile extends StatelessWidget {
  final Entry entry;
  final double running;
  final Party party;
  const EntryTile({super.key, required this.entry, required this.running, required this.party});
  @override
  Widget build(BuildContext context) {
    final s = Store.I;
    final e = entry;
    final c = e.gave ? K.give : K.get;
    final hasPhoto = e.photo != null && File(e.photo!).existsSync();
    return Pressable(
      scale: .98,
      onTap: () => Navigator.push(context, smooth(EntryForm(party: party, gave: e.gave, edit: e))),
      child: CardBox(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        radius: 18,
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(13)),
            child: Icon(e.gave ? Icons.north_east_rounded : Icons.south_west_rounded, color: c, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.note.isEmpty ? (e.gave ? tr('You gave') : tr('You got')) : e.note,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: K.ink)),
              const SizedBox(height: 2),
              Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(DateFormat('h:mm a').format(e.date), style: TextStyle(color: K.muted, fontSize: 11.5)),
                if (e.due != null) Tag('${tr('Due')} ${DateFormat('d MMM').format(e.due!)}', fg: K.dark ? K.gold : K.goldInk, bg: K.goldSoft, icon: Icons.alarm_rounded),
                if (hasPhoto) Tag(tr('Bill'), fg: K.teal, bg: K.tealSoft, icon: Icons.image_rounded),
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${e.gave ? '-' : '+'} ${s.money(e.amount)}', style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 15)),
            Text('${tr('Bal.')} ${s.money(running, sign: true)}', style: TextStyle(color: K.muted, fontSize: 11)),
          ]),
        ]),
      ),
    );
  }
}
