import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../data/store.dart';
import '../theme.dart';
import '../widgets/motion.dart';

/// Dashboard: animated header with balances, quick actions, 7-day chart, recent activity
class HomeTab extends StatelessWidget {
  final void Function(String) onSoon;
  const HomeTab({super.key, required this.onSoon});

  String _greet() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Store.I,
      builder: (_, __) {
        final s = Store.I;
        return CustomScrollView(physics: const BouncingScrollPhysics(), slivers: [
          SliverToBoxAdapter(child: _header(context, s)),
          SliverToBoxAdapter(child: FadeSlide(delay: 350, child: _actions())),
          if (s.entries.isEmpty)
            SliverToBoxAdapter(child: FadeSlide(delay: 450, child: _empty(s)))
          else ...[
            SliverToBoxAdapter(child: FadeSlide(delay: 450, child: _chart(s))),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
                child: Row(children: [
                  const Text('Recent activity', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  TextButton(onPressed: () => onSoon('Full history'), child: const Text('See all')),
                ]),
              ),
            ),
            SliverList.builder(
              itemCount: s.recent.length,
              itemBuilder: (_, i) => FadeSlide(delay: 500 + i * 70, from: const Offset(.08, 0), child: _entryRow(s, s.recent[i])),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ]);
      },
    );
  }

  Widget _header(BuildContext context, Store s) {
    final top = MediaQuery.of(context).padding.top;
    final net = s.toGet - s.toGive;
    return SizedBox(
      height: top + 330,
      child: Stack(children: [
        // background image with a slow zoom-in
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
        // greeting row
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
                alignment: Alignment.center,
                decoration: BoxDecoration(gradient: K.goldGrad, borderRadius: BorderRadius.circular(15)),
                child: Text(
                  (s.business.isEmpty ? 'K' : s.business[0]).toUpperCase(),
                  style: const TextStyle(color: K.emeraldInk, fontWeight: FontWeight.w700, fontSize: 20),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${_greet()}${s.owner.isEmpty ? '' : ', ${s.owner.split(' ').first}'}',
                      style: TextStyle(color: K.mint.withValues(alpha: .95), fontSize: 12.5)),
                  Text(s.business, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 19)),
                ]),
              ),
              _glassIcon(Icons.notifications_none_rounded, () => onSoon('Reminders')),
            ]),
          ),
        ),
        // balance card (glass)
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
                      Text('Net balance', style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 13)),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: K.gold.withValues(alpha: .9), borderRadius: BorderRadius.circular(20)),
                        child: Text(s.cur.code, style: const TextStyle(color: K.emeraldInk, fontWeight: FontWeight.w700, fontSize: 11.5)),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    CountUp(
                      value: net,
                      format: (v) => s.money(v, sign: true),
                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700, height: 1.2),
                    ),
                    Text(
                      net >= 0 ? 'Overall, people owe you' : 'Overall, you owe people',
                      style: TextStyle(color: K.mint.withValues(alpha: .9), fontSize: 12),
                    ),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: _pill('You will get', s.toGet, K.get, Icons.south_west_rounded, s)),
                      const SizedBox(width: 10),
                      Expanded(child: _pill('You will give', s.toGive, K.give, Icons.north_east_rounded, s)),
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
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 16, color: c),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: K.sub, fontSize: 11)),
              CountUp(value: v, format: (x) => s.money(x), style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 14)),
            ]),
          ),
        ]),
      );

  Widget _actions() {
    final items = [
      (Icons.person_add_alt_1_rounded, 'Customer', K.emerald, K.mintSoft),
      (Icons.local_shipping_rounded, 'Supplier', const Color(0xFFB7791F), K.goldSoft),
      (Icons.account_balance_wallet_rounded, 'Cashbook', const Color(0xFF1F7A8C), const Color(0xFFDDF1F5)),
      (Icons.picture_as_pdf_rounded, 'Statement', K.give, K.giveSoft),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 0),
      child: Row(children: [
        for (final (icon, label, fg, bg) in items)
          Expanded(
            child: Pressable(
              onTap: () => onSoon(label),
              child: Column(children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
                  child: Icon(icon, color: fg, size: 26),
                ),
                const SizedBox(height: 7),
                Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: K.ink)),
              ]),
            ),
          ),
      ]),
    );
  }

  Widget _chart(Store s) {
    final w = s.week();
    final maxV = w.fold<double>(1, (a, d) => math.max(a, math.max(d.$1, d.$2)));
    final now = DateTime.now();
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 24, 18, 0),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: K.shadow(.05)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('Last 7 days', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const Spacer(),
          _legend(K.give, 'Gave'),
          const SizedBox(width: 12),
          _legend(K.get, 'Got'),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          height: 130,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1200),
            curve: Curves.easeOutCubic,
            builder: (_, t, __) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      _bar(w[i].$1 / maxV * t, K.give),
                      const SizedBox(width: 4),
                      _bar(w[i].$2 / maxV * t, K.get),
                    ]),
                    const SizedBox(height: 6),
                    Text(
                      DateFormat('E').format(now.subtract(Duration(days: 6 - i))).substring(0, 2),
                      style: TextStyle(fontSize: 11, color: i == 6 ? K.emerald : K.muted, fontWeight: i == 6 ? FontWeight.w700 : FontWeight.w500),
                    ),
                  ]),
                ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _bar(double f, Color c) => Container(
        width: 9,
        height: 4 + 96 * f,
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [c.withValues(alpha: .55), c]),
          borderRadius: BorderRadius.circular(6),
        ),
      );

  Widget _legend(Color c, String t) => Row(children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 5),
        Text(t, style: const TextStyle(fontSize: 12, color: K.sub)),
      ]);

  Widget _entryRow(Store s, Entry e) {
    final p = s.party(e.partyId);
    final name = p?.name ?? 'Unknown';
    final c = e.gave ? K.give : K.get;
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: K.line)),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: K.mintSoft, borderRadius: BorderRadius.circular(14)),
          child: Text(name[0].toUpperCase(), style: const TextStyle(color: K.emerald, fontWeight: FontWeight.w700, fontSize: 17)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              '${p?.type == PartyType.supplier ? 'Supplier' : 'Customer'} · ${DateFormat('d MMM, h:mm a').format(e.date)}',
              style: const TextStyle(color: K.muted, fontSize: 11.5),
            ),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(s.money(e.amount), style: TextStyle(color: c, fontWeight: FontWeight.w700)),
          Container(
            margin: const EdgeInsets.only(top: 3),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: c.withValues(alpha: .1), borderRadius: BorderRadius.circular(8)),
            child: Text(e.gave ? 'You gave' : 'You got', style: TextStyle(color: c, fontSize: 10.5, fontWeight: FontWeight.w600)),
          ),
        ]),
      ]),
    );
  }

  Widget _empty(Store s) => Container(
        margin: const EdgeInsets.fromLTRB(18, 26, 18, 0),
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), boxShadow: K.shadow(.05)),
        child: Column(children: [
          Floaty(child: Image.asset('assets/images/empty_customers.webp', height: 170)),
          const Text('Your ledger is empty', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('Add your first customer to start tracking credit and payments.',
              textAlign: TextAlign.center, style: TextStyle(color: K.sub, height: 1.5)),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
              child: Pressable(
                onTap: () => onSoon('Adding customers'),
                child: Container(
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(gradient: K.heroGrad, borderRadius: BorderRadius.circular(16)),
                  child: const Text('Add customer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Pressable(
                onTap: s.loadDemo,
                child: Container(
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: K.goldSoft, borderRadius: BorderRadius.circular(16)),
                  child: const Text('Try demo data', style: TextStyle(color: Color(0xFF8A5A00), fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ]),
        ]),
      );
}
