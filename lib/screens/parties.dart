import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../data/store.dart';
import '../i18n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import 'entry_form.dart';
import 'party.dart';
import 'party_form.dart';

enum _Sort { recent, amount, name }

/// Customers / suppliers list with search, sort and totals
class PartiesTab extends StatefulWidget {
  const PartiesTab({super.key});
  @override
  State<PartiesTab> createState() => _PartiesTabState();
}

class _PartiesTabState extends State<PartiesTab> {
  PartyType _type = PartyType.customer;
  String _q = '';
  _Sort _sort = _Sort.recent;

  @override
  Widget build(BuildContext context) {
    final s = Store.I;
    var list = s.partiesOf(_type);
    if (_q.isNotEmpty) {
      final q = _q.toLowerCase();
      list = list.where((p) => p.name.toLowerCase().contains(q) || p.phone.contains(q)).toList();
    }
    switch (_sort) {
      case _Sort.recent:
        list.sort((a, b) => (s.lastActivity(b.id) ?? b.created).compareTo(s.lastActivity(a.id) ?? a.created));
      case _Sort.amount:
        list.sort((a, b) => s.balanceOf(b.id).abs().compareTo(s.balanceOf(a.id).abs()));
      case _Sort.name:
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    final isC = _type == PartyType.customer;
    return SafeArea(
      bottom: false,
      child: Stack(children: [
        CustomScrollView(physics: const BouncingScrollPhysics(), slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FadeSlide(child: Text(tr('Parties'), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: K.ink))),
                const SizedBox(height: 14),
                FadeSlide(delay: 60, child: _segment(s)),
                const SizedBox(height: 14),
                FadeSlide(
                  delay: 120,
                  child: Row(children: [
                    Expanded(child: _total(tr('You will get'), s.totalGet(_type), K.get, s)),
                    const SizedBox(width: 10),
                    Expanded(child: _total(tr('You will give'), s.totalGive(_type), K.give, s)),
                  ]),
                ),
                const SizedBox(height: 14),
                FadeSlide(
                  delay: 160,
                  child: TextField(
                    onChanged: (v) => setState(() => _q = v),
                    decoration: InputDecoration(
                      hintText: isC ? tr('Search customers') : tr('Search suppliers'),
                      prefixIcon: const Icon(Icons.search_rounded),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                FadeSlide(
                  delay: 200,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      _chip(_Sort.recent, tr('Recent'), Icons.schedule_rounded),
                      _chip(_Sort.amount, tr('Highest amount'), Icons.trending_up_rounded),
                      _chip(_Sort.name, tr('Name A-Z'), Icons.sort_by_alpha_rounded),
                    ]),
                  ),
                ),
                const SizedBox(height: 8),
              ]),
            ),
          ),
          if (list.isEmpty)
            SliverToBoxAdapter(
              child: FadeSlide(
                delay: 200,
                child: EmptyState(
                  image: 'assets/images/empty_customers.webp',
                  title: _q.isNotEmpty ? tr('Nothing found') : (isC ? tr('No customers yet') : tr('No suppliers yet')),
                  text: _q.isNotEmpty ? tr('Try another name or number') : tr('Tap the button below to add the first one.'),
                ),
              ),
            )
          else
            SliverList.builder(
              itemCount: list.length,
              itemBuilder: (_, i) => FadeSlide(
                key: ValueKey('${_type.name}${list[i].id}'),
                delay: 40 * (i < 10 ? i : 10),
                from: const Offset(0, .25),
                child: PartyTile(party: list[i]),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 180)),
        ]),
        Positioned(
          right: 20,
          left: 20,
          bottom: 104 + MediaQuery.of(context).padding.bottom,
          child: Center(
            child: SizedBox(
              width: 220,
              child: BigButton(isC ? tr('Add customer') : tr('Add supplier'),
                  icon: Icons.person_add_alt_1_rounded,
                  height: 50,
                  onTap: () => Navigator.push(context, smooth(PartyForm(type: _type)))),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _segment(Store s) {
    final isC = _type == PartyType.customer;
    return Container(
      height: 52,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(color: K.card2, borderRadius: BorderRadius.circular(18), border: Border.all(color: K.line)),
      child: Stack(children: [
        AnimatedAlign(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          alignment: isC ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
          child: FractionallySizedBox(
            widthFactor: .5,
            child: Container(decoration: BoxDecoration(gradient: K.heroGrad, borderRadius: BorderRadius.circular(14))),
          ),
        ),
        Row(children: [
          for (final t in PartyType.values)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _type = t),
                child: Center(
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 250),
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      color: _type == t ? Colors.white : K.sub,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                    child: Text('${t == PartyType.customer ? tr('Customers') : tr('Suppliers')} (${s.partiesOf(t).length})'),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }

  Widget _total(String label, double v, Color c, Store s) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: c.withValues(alpha: K.dark ? .16 : .08), borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(color: K.sub, fontSize: 11.5)),
          CountUp(value: v, format: (x) => s.money(x), style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 16)),
        ]),
      );

  Widget _chip(_Sort v, String label, IconData icon) {
    final sel = _sort == v;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Pressable(
        onTap: () => setState(() => _sort = v),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: sel ? K.primary : K.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: sel ? K.primary : K.line),
          ),
          child: Row(children: [
            Icon(icon, size: 15, color: sel ? Colors.white : K.sub),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(color: sel ? Colors.white : K.sub, fontSize: 12.5, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

/// One party row: avatar, name, last activity, balance
class PartyTile extends StatelessWidget {
  final Party party;
  final VoidCallback? onTap;
  const PartyTile({super.key, required this.party, this.onTap});
  @override
  Widget build(BuildContext context) {
    final s = Store.I;
    final b = s.balanceOf(party.id);
    final last = s.lastActivity(party.id);
    final c = b > 0 ? K.get : (b < 0 ? K.give : K.muted);
    return Pressable(
      scale: .98,
      onTap: onTap ?? () => Navigator.push(context, smooth(PartyScreen(party: party))),
      child: CardBox(
        margin: const EdgeInsets.fromLTRB(18, 0, 18, 10),
        padding: const EdgeInsets.all(14),
        radius: 20,
        child: Row(children: [
          Hero(tag: 'av${party.id}', child: Avatar(party.name)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(party.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: K.ink, fontSize: 15)),
              Text(
                last == null ? (party.phone.isEmpty ? tr('No entries yet') : party.phone) : '${tr('Last')}: ${DateFormat('d MMM yyyy').format(last)}',
                style: TextStyle(color: K.muted, fontSize: 11.5),
              ),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(s.money(b), style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 15)),
            Text(b > 0 ? tr('You will get') : (b < 0 ? tr('You will give') : tr('Settled')), style: TextStyle(color: c, fontSize: 10.5)),
          ]),
        ]),
      ),
    );
  }
}

/// "+" → Entry: pick who the entry is for, then open the entry form
void pickPartyForEntry(BuildContext context) {
  final s = Store.I;
  if (s.parties.isEmpty) {
    snack(context, tr('Add a customer or supplier first'));
    Navigator.push(context, smooth(const PartyForm(type: PartyType.customer)));
    return;
  }
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (c) => _PickParty(onPick: (p) {
      Navigator.pop(c);
      Navigator.push(context, smooth(EntryForm(party: p, gave: true)));
    }),
  );
}

class _PickParty extends StatefulWidget {
  final void Function(Party) onPick;
  const _PickParty({required this.onPick});
  @override
  State<_PickParty> createState() => _PickPartyState();
}

class _PickPartyState extends State<_PickParty> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final s = Store.I;
    final list = s.parties.where((p) => _q.isEmpty || p.name.toLowerCase().contains(_q.toLowerCase())).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .75,
      maxChildSize: .94,
      builder: (_, sc) => Column(children: [
        sheetHeader(tr('Entry for whom?')),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: TextField(
            autofocus: false,
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(hintText: tr('Search'), prefixIcon: const Icon(Icons.search_rounded)),
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: sc,
            itemCount: list.length,
            itemBuilder: (_, i) => PartyTile(party: list[i], onTap: () => widget.onPick(list[i])),
          ),
        ),
      ]),
    );
  }
}
