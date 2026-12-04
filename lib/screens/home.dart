import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../data/share.dart';
import '../data/store.dart';
import '../i18n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import 'cashbook.dart';
import 'party.dart';
import 'party_form.dart';

/// Dashboard: animated header with balances, quick actions, dues, 7-day chart, recent activity
class HomeTab extends StatelessWidget {
  final void Function(int) onTab;
  const HomeTab({super.key, required this.onTab});

  String _greet() {
    final h = DateTime.now().hour;
    if (h < 12) return tr('Good morning');
    if (h < 17) return tr('Good afternoon');
    return tr('Good evening');
  }

  @override
  Widget build(BuildContext context) {
    final s = Store.I;
    final recent = s.recent();
    final dues = s.dues;
    return CustomScrollView(physics: const BouncingScrollPhysics(), slivers: [
      SliverToBoxAdapter(child: _header(context, s)),
      SliverToBoxAdapter(child: FadeSlide(delay: 300, child: _actions(context))),
      if (dues.isNotEmpty) SliverToBoxAdapter(child: FadeSlide(delay: 380, child: _dues(context, s, dues))),
      if (s.entries.isEmpty)
        SliverToBoxAdapter(child: FadeSlide(delay: 450, child: _empty(context, s)))
      else ...[
        SliverToBoxAdapter(child: FadeSlide(delay: 450, child: _chart(s))),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 24, 10, 4),
            child: SectionTitle(
              tr('Recent activity'),
              trailing: TextButton(onPressed: () => onTab(1), child: Text(tr('See all'), style: TextStyle(color: K.primary))),
            ),
          ),
        ),
        SliverList.builder(
          itemCount: recent.length,
          itemBuilder: (_, i) => FadeSlide(delay: 500 + i * 70, from: const Offset(.08, 0), child: _entryRow(context, s, recent[i])),
        ),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 130)),
    ]);
  }

  Widget _header(BuildContext context, Store s) {
    final top = MediaQuery.of(context).padding.top;
    final toGet = s.totalGet(), toGive = s.totalGive();
    final net = toGet - toGive;
    final b = s.biz!;
    final owner = b.owner.trim().split(' ').first;
    final greet = owner.isEmpty || owner.toLowerCase() == b.name.trim().split(' ').first.toLowerCase() ? _greet() : '${_greet()}, $owner';
    return SizedBox(
      height: top + 330,
      child: Stack(children: [
        Positioned.fill(
          bottom: 60,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
            child: Stack(fit: StackFit.expand, children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 1.25, end: 1),
                duration: const Duration(milliseconds: 1600),
                curve: Curves.easeOutCubic,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: Image.asset('assets/images/header_bg.webp', fit: BoxFit.cover, alignment: Alignment.topCenter),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [K.emeraldInk.withValues(alpha: .25), K.emeraldInk.withValues(alpha: .7)],
                  ),
                ),
              ),
            ]),
          ),
        ),
        Positioned(
          top: top + 14,
          left: 22,
          right: 16,
          child: FadeSlide(
            from: const Offset(0, -.4),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: const Color(0xFFFCF5EC), borderRadius: BorderRadius.circular(15)),
                child: Image.asset('assets/images/logo.webp'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(greet, style: TextStyle(color: K.mint.withValues(alpha: .95), fontSize: 12.5)),
                  Text(b.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 19)),
                ]),
              ),
              _glassIcon(Icons.account_balance_wallet_rounded, () => Navigator.push(context, smooth(const CashbookScreen()))),
            ]),
          ),
        ),
        Positioned(
          left: 18,
          right: 18,
          bottom: 0,
          child: FadeSlide(
            delay: 150,
            from: const Offset(0, .3),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: Colors.white.withValues(alpha: .28)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text(tr('Net balance'), style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 13)),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: K.gold.withValues(alpha: .9), borderRadius: BorderRadius.circular(20)),
                        child: Text('${s.cur.flag} ${s.cur.code}',
                            style: const TextStyle(color: K.emeraldInk, fontWeight: FontWeight.w700, fontSize: 11.5)),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    CountUp(
                      value: net,
                      format: (v) => s.money(v, sign: true),
                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700, height: 1.2),
                    ),
                    Text(
                      net >= 0 ? tr('Overall, people owe you') : tr('Overall, you owe people'),
                      style: TextStyle(color: K.mint.withValues(alpha: .9), fontSize: 12),
                    ),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: _pill(tr('You will get'), toGet, K.get, Icons.south_west_rounded, s)),
                      const SizedBox(width: 10),
                      Expanded(child: _pill(tr('You will give'), toGive, K.give, Icons.north_east_rounded, s)),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _glassIcon(IconData i, VoidCallback onTap) => Pressable(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: .25)),
          ),
          child: Icon(i, color: Colors.white),
        ),
      );

  Widget _pill(String label, double v, Color c, IconData icon, Store s) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: K.card, borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 16, color: c),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: K.sub, fontSize: 11)),
              CountUp(value: v, format: (x) => s.money(x), style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 14)),
            ]),
          ),
        ]),
      );

  Widget _actions(BuildContext context) {
    final items = <(IconData, String, Color, Color, VoidCallback)>[
      (Icons.person_add_alt_1_rounded, tr('Customer'), K.primary, K.mintSoft,
          () => Navigator.push(context, smooth(const PartyForm(type: PartyType.customer)))),
      (Icons.local_shipping_rounded, tr('Supplier'), K.goldInk, K.goldSoft,
          () => Navigator.push(context, smooth(const PartyForm(type: PartyType.supplier)))),
      (Icons.account_balance_wallet_rounded, tr('Cashbook'), K.teal, K.tealSoft,
          () => Navigator.push(context, smooth(const CashbookScreen()))),
      (Icons.picture_as_pdf_rounded, tr('Report'), K.give, K.giveSoft, () => onTab(2)),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 22, 14, 0),
      child: Row(children: [
        for (final (icon, label, fg, bg, onTap) in items)
          Expanded(
            child: Pressable(
              onTap: onTap,
              child: Column(children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
                  child: Icon(icon, color: K.dark ? Colors.white : fg, size: 26),
                ),
                const SizedBox(height: 7),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: K.ink)),
              ]),
            ),
          ),
      ]),
    );
  }

  Widget _dues(BuildContext context, Store s, List<Entry> dues) {
    final today = DateTime.now();
    final t0 = DateTime(today.year, today.month, today.day);
    return CardBox(
      margin: const EdgeInsets.fromLTRB(18, 22, 18, 0),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: K.goldSoft, borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.alarm_rounded, color: K.dark ? K.gold : K.goldInk, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text('${tr('Payments due')} (${dues.length})', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: K.ink)),
          ),
        ]),
        const SizedBox(height: 6),
        for (final e in dues.take(3))
          Builder(builder: (_) {
            final p = s.party(e.partyId);
            if (p == null) return const SizedBox();
            final d = DateTime(e.due!.year, e.due!.month, e.due!.day);
            final days = d.difference(t0).inDays;
            final label = days < 0
                ? '${-days} ${tr('days overdue')}'
                : days == 0
                    ? tr('Due today')
                    : '${tr('Due in')} $days ${tr('days')}';
            final c = days <= 0 ? K.give : K.goldInk;
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 0),
              onTap: () => Navigator.push(context, smooth(PartyScreen(party: p))),
              leading: Avatar(p.name, size: 40),
              title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: K.ink)),
              subtitle: Text(label, style: TextStyle(color: K.dark && c == K.goldInk ? K.gold : c, fontSize: 12, fontWeight: FontWeight.w600)),
              trailing: IconButton(
                tooltip: tr('Remind'),
                onPressed: () => remindWhatsApp(p),
                icon: Icon(Icons.send_rounded, color: K.get),
              ),
            );
          }),
      ]),
    );
  }

  Widget _chart(Store s) {
    final now = DateTime.now();
    final w = s.daily(now.subtract(const Duration(days: 6)), now);
    final maxV = w.fold<double>(1, (a, d) => math.max(a, math.max(d.$2, d.$3)));
    return CardBox(
      margin: const EdgeInsets.fromLTRB(18, 22, 18, 0),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      radius: 26,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(tr('Last 7 days'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: K.ink))),
          legend(K.give, tr('Gave')),
          const SizedBox(width: 12),
          legend(K.get, tr('Got')),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          height: 130,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1200),
            curve: Curves.easeOutCubic,
            builder: (_, t, __) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < w.length; i++)
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      bar(w[i].$2 / maxV * t, K.give),
                      const SizedBox(width: 4),
                      bar(w[i].$3 / maxV * t, K.get),
                    ]),
                    const SizedBox(height: 6),
                    Text(
                      DateFormat('E').format(w[i].$1).substring(0, 2),
                      style: TextStyle(fontSize: 11, color: i == w.length - 1 ? K.primary : K.muted, fontWeight: i == w.length - 1 ? FontWeight.w700 : FontWeight.w500),
                    ),
                  ]),
                ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _entryRow(BuildContext context, Store s, Entry e) {
    final p = s.party(e.partyId);
    final name = p?.name ?? '?';
    final c = e.gave ? K.give : K.get;
    return Pressable(
      scale: .98,
      onTap: p == null ? null : () => Navigator.push(context, smooth(PartyScreen(party: p))),
      child: CardBox(
        margin: const EdgeInsets.fromLTRB(18, 0, 18, 10),
        padding: const EdgeInsets.all(14),
        radius: 20,
        child: Row(children: [
          Avatar(name, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: K.ink)),
              Text(
                e.note.isNotEmpty ? e.note : DateFormat('d MMM, h:mm a').format(e.date),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: K.muted, fontSize: 11.5),
              ),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(s.money(e.amount), style: TextStyle(color: c, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Tag(e.gave ? tr('You gave') : tr('You got'), fg: c, bg: c.withValues(alpha: .1)),
          ]),
        ]),
      ),
    );
  }

  Widget _empty(BuildContext context, Store s) => CardBox(
        margin: const EdgeInsets.fromLTRB(18, 24, 18, 0),
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 20),
        radius: 28,
        child: EmptyState(
          image: 'assets/images/empty_customers.webp',
          title: tr('Your ledger is empty'),
          text: tr('Add your first customer to start tracking credit and payments.'),
          action: Row(children: [
            Expanded(
              child: BigButton(tr('Add customer'),
                  height: 50, onTap: () => Navigator.push(context, smooth(const PartyForm(type: PartyType.customer)))),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BigButton(tr('Try demo data'), height: 50, gradient: K.goldGrad, fg: K.emeraldInk, onTap: s.loadDemo),
            ),
          ]),
        ),
      );
}

Widget bar(double f, Color c) => Container(
      width: 9,
      height: 4 + 96 * f.clamp(0.0, 1.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [c.withValues(alpha: .55), c]),
        borderRadius: BorderRadius.circular(6),
      ),
    );

Widget legend(Color c, String t) => Row(children: [
      Container(width: 9, height: 9, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
      const SizedBox(width: 5),
      Text(t, style: TextStyle(fontSize: 12, color: K.sub)),
    ]);
