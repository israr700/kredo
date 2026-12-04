import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../data/share.dart';
import '../data/store.dart';
import '../i18n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import 'cashbook.dart';
import 'home.dart' show bar, legend;
import 'parties.dart';

enum _Period { today, week, month, year, all }

/// Reports: totals for a period, chart, top balances, dues, PDF export
class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});
  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  _Period _p = _Period.month;
  bool _busy = false;

  (DateTime, DateTime) _range() {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    switch (_p) {
      case _Period.today:
        return (DateTime(now.year, now.month, now.day), end);
      case _Period.week:
        return (DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6)), end);
      case _Period.month:
        return (DateTime(now.year, now.month, 1), end);
      case _Period.year:
        return (DateTime(now.year, 1, 1), end);
      case _Period.all:
        final es = Store.I.entries;
        final first = es.isEmpty ? now : es.map((e) => e.date).reduce((a, b) => a.isBefore(b) ? a : b);
        return (DateTime(first.year, first.month, first.day), end);
    }
  }

  String _label(_Period p) => switch (p) {
        _Period.today => tr('Today'),
        _Period.week => tr('7 days'),
        _Period.month => tr('This month'),
        _Period.year => tr('This year'),
        _Period.all => tr('All time'),
      };

  Future<void> _pdf() async {
    setState(() => _busy = true);
    try {
      final (a, b) = _range();
      await shareBusinessReport(a, b, _label(_p));
    } catch (e) {
      if (mounted) snack(context, '$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = Store.I;
    final (from, to) = _range();
    final es = s.entries.where((e) => !e.date.isBefore(from) && !e.date.isAfter(to)).toList();
    final gave = es.where((e) => e.gave).fold(0.0, (a, e) => a + e.amount);
    final got = es.where((e) => !e.gave).fold(0.0, (a, e) => a + e.amount);
    final top = [...s.parties]..sort((a, b) => s.balanceOf(b.id).compareTo(s.balanceOf(a.id)));
    final topGet = top.where((p) => s.balanceOf(p.id) > 0).take(5).toList();
    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 130), physics: const BouncingScrollPhysics(), children: [
        FadeSlide(
          child: Row(children: [
            Expanded(child: Text(tr('Reports'), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: K.ink))),
            IconButton.filledTonal(
              onPressed: _busy ? null : _pdf,
              icon: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.picture_as_pdf_rounded),
              tooltip: tr('Export PDF'),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        FadeSlide(
          delay: 60,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final p in _Period.values)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Pressable(
                    onTap: () => setState(() => _p = p),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: _p == p ? K.primary : K.card,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: _p == p ? K.primary : K.line),
                      ),
                      child: Text(_label(p),
                          style: TextStyle(color: _p == p ? Colors.white : K.sub, fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlide(
          delay: 100,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(gradient: K.heroGrad, borderRadius: BorderRadius.circular(26), boxShadow: K.shadow(.18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${_label(_p)} · ${DateFormat('d MMM').format(from)} - ${DateFormat('d MMM yyyy').format(to)}',
                  style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 12.5)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _stat(tr('You gave'), gave, const Color(0xFFFFB0B2), s)),
                Expanded(child: _stat(tr('You got'), got, const Color(0xFF7CF0C4), s)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _stat(tr('Entries'), es.length.toDouble(), Colors.white, s, plain: true)),
                Expanded(child: _stat(tr('Collection rate'), gave == 0 ? 0 : (got / gave * 100).clamp(0, 999).toDouble(), K.gold, s, pct: true)),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        FadeSlide(delay: 140, child: _chart(s, from, to)),
        const SizedBox(height: 14),
        FadeSlide(
          delay: 180,
          child: Row(children: [
            Expanded(child: _tile(Icons.south_west_rounded, tr('You will get'), s.money(s.totalGet()), K.get)),
            const SizedBox(width: 10),
            Expanded(child: _tile(Icons.north_east_rounded, tr('You will give'), s.money(s.totalGive()), K.give)),
          ]),
        ),
        const SizedBox(height: 10),
        FadeSlide(
          delay: 200,
          child: Pressable(
            onTap: () => Navigator.push(context, smooth(const CashbookScreen())),
            child: _tile(Icons.account_balance_wallet_rounded, tr('Cash in hand'), s.money(s.cashInHand, sign: true), K.teal, arrow: true),
          ),
        ),
        const SizedBox(height: 22),
        if (topGet.isNotEmpty) ...[
          FadeSlide(delay: 220, child: SectionTitle(tr('Top balances to collect'))),
          for (var i = 0; i < topGet.length; i++)
            FadeSlide(
              delay: 240 + i * 50,
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 0), child: _rank(i, topGet[i], s)),
            ),
        ],
        const SizedBox(height: 14),
        FadeSlide(
          delay: 300,
          child: BigButton(tr('Export PDF report'), icon: Icons.picture_as_pdf_rounded, gradient: K.goldGrad, fg: K.emeraldInk, onTap: _busy ? null : _pdf),
        ),
      ]),
    );
  }

  Widget _stat(String label, double v, Color c, Store s, {bool plain = false, bool pct = false}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: .75), fontSize: 12)),
        CountUp(
          value: v,
          format: (x) => plain ? x.round().toString() : (pct ? '${x.round()}%' : s.money(x)),
          style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 19),
        ),
      ]);

  Widget _tile(IconData icon, String label, String value, Color c, {bool arrow = false}) => CardBox(
        padding: const EdgeInsets.all(14),
        radius: 20,
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: c, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: K.sub, fontSize: 11.5)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(value, style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ]),
          ),
          if (arrow) Icon(Icons.chevron_right_rounded, color: K.muted),
        ]),
      );

  Widget _chart(Store s, DateTime from, DateTime to) {
    var days = s.daily(from, to);
    // long periods: group into up to 12 buckets
    final buckets = <(String, double, double)>[];
    if (days.length <= 10) {
      for (final d in days) {
        buckets.add((DateFormat(days.length == 1 ? 'd MMM' : 'E').format(d.$1), d.$2, d.$3));
      }
    } else {
      final size = (days.length / 10).ceil();
      for (var i = 0; i < days.length; i += size) {
        final part = days.sublist(i, math.min(i + size, days.length));
        buckets.add((
          DateFormat(size >= 28 ? 'MMM' : 'd/M').format(part.first.$1),
          part.fold(0.0, (a, d) => a + d.$2),
          part.fold(0.0, (a, d) => a + d.$3),
        ));
      }
    }
    final maxV = buckets.fold<double>(1, (a, b) => math.max(a, math.max(b.$2, b.$3)));
    return CardBox(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      radius: 24,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(tr('Money flow'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: K.ink))),
          legend(K.give, tr('Gave')),
          const SizedBox(width: 12),
          legend(K.get, tr('Got')),
        ]),
        const SizedBox(height: 14),
        SizedBox(
          height: 130,
          child: TweenAnimationBuilder<double>(
            key: ValueKey(_p),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (_, t, __) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final b in buckets)
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      bar(b.$2 / maxV * t, K.give),
                      const SizedBox(width: 3),
                      bar(b.$3 / maxV * t, K.get),
                    ]),
                    const SizedBox(height: 6),
                    Text(b.$1, maxLines: 1, overflow: TextOverflow.clip, style: TextStyle(fontSize: 10, color: K.muted)),
                  ]),
                ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _rank(int i, Party p, Store s) => PartyTileRank(index: i, party: p);
}

/// Ranked party row (reports)
class PartyTileRank extends StatelessWidget {
  final int index;
  final Party party;
  const PartyTileRank({super.key, required this.index, required this.party});
  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      PartyTile(party: party),
      PositionedDirectional(
        start: 12,
        top: 4,
        child: Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(gradient: K.goldGrad, shape: BoxShape.circle, border: Border.all(color: K.card, width: 2)),
          child: Text('${index + 1}', style: const TextStyle(color: K.emeraldInk, fontSize: 11, fontWeight: FontWeight.w700)),
        ),
      ),
    ]);
  }
}
