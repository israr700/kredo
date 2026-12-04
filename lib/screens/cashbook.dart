import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../data/store.dart';
import '../i18n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/pickers.dart';

/// Cashbook: daily cash in / cash out and cash in hand
class CashbookScreen extends StatelessWidget {
  const CashbookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Store.I,
      builder: (context, _) {
        final s = Store.I;
        final list = s.cash;
        final now = DateTime.now();
        final today = list.where((c) => c.date.year == now.year && c.date.month == now.month && c.date.day == now.day);
        final tin = today.where((c) => c.isIn).fold(0.0, (a, c) => a + c.amount);
        final tout = today.where((c) => !c.isIn).fold(0.0, (a, c) => a + c.amount);
        return Scaffold(
          appBar: AppBar(title: Text(tr('Cashbook'))),
          body: Column(children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(18, 6, 18, 20), children: [
                FadeSlide(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(gradient: K.heroGrad, borderRadius: BorderRadius.circular(26), boxShadow: K.shadow(.2)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        const Icon(Icons.account_balance_wallet_rounded, color: K.gold),
                        const SizedBox(width: 8),
                        Text(tr('Cash in hand'), style: TextStyle(color: Colors.white.withValues(alpha: .85))),
                      ]),
                      const SizedBox(height: 6),
                      CountUp(
                        value: s.cashInHand,
                        format: (v) => s.money(v, sign: true),
                        style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(child: _mini('${tr('Today')} · ${tr('In')}', s.money(tin), const Color(0xFF7CF0C4))),
                        Expanded(child: _mini('${tr('Today')} · ${tr('Out')}', s.money(tout), const Color(0xFFFFB0B2))),
                      ]),
                    ]),
                  ),
                ),
                const SizedBox(height: 18),
                if (list.isEmpty)
                  EmptyState(
                    image: 'assets/images/empty_entries.webp',
                    title: tr('No cash entries'),
                    text: tr('Record the cash that comes in and goes out of your shop every day.'),
                  )
                else
                  for (var i = 0; i < list.length; i++) ...[
                    if (i == 0 || !_same(list[i - 1].date, list[i].date))
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                        child: Text(DateFormat('EEEE, d MMM yyyy').format(list[i].date),
                            style: TextStyle(color: K.muted, fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    FadeSlide(
                      key: ValueKey(list[i].id),
                      delay: 30 * (i < 12 ? i : 12),
                      child: _row(context, s, list[i]),
                    ),
                  ],
              ]),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
              decoration: BoxDecoration(color: K.card, boxShadow: K.shadow(.08)),
              child: Row(children: [
                Expanded(
                    child: BigButton(tr('Cash out'),
                        icon: Icons.remove_rounded, gradient: K.giveGrad, onTap: () => _add(context, false))),
                const SizedBox(width: 12),
                Expanded(
                    child: BigButton(tr('Cash in'), icon: Icons.add_rounded, gradient: K.getGrad, onTap: () => _add(context, true))),
              ]),
            ),
          ]),
        );
      },
    );
  }

  static bool _same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _mini(String label, String v, Color c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: .75), fontSize: 11.5)),
        Text(v, style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 15)),
      ]);

  Widget _row(BuildContext context, Store s, Cash c) {
    final col = c.isIn ? K.get : K.give;
    return Dismissible(
      key: ValueKey('d${c.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirm(context, tr('Delete this entry?'), c.note.isEmpty ? s.money(c.amount) : c.note, ok: tr('Delete')),
      onDismissed: (_) => s.deleteCash(c),
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(color: K.giveSoft, borderRadius: BorderRadius.circular(18)),
        child: const Icon(Icons.delete_outline_rounded, color: K.give),
      ),
      child: CardBox(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        radius: 18,
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: col.withValues(alpha: .12), borderRadius: BorderRadius.circular(13)),
            child: Icon(c.isIn ? Icons.add_rounded : Icons.remove_rounded, color: col),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.note.isEmpty ? (c.isIn ? tr('Cash in') : tr('Cash out')) : c.note,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: K.ink)),
              Text(DateFormat('h:mm a').format(c.date), style: TextStyle(color: K.muted, fontSize: 11.5)),
            ]),
          ),
          Text('${c.isIn ? '+' : '-'} ${s.money(c.amount)}', style: TextStyle(color: col, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }

  void _add(BuildContext context, bool isIn) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _CashSheet(isIn: isIn),
    );
  }
}

class _CashSheet extends StatefulWidget {
  final bool isIn;
  const _CashSheet({required this.isIn});
  @override
  State<_CashSheet> createState() => _CashSheetState();
}

class _CashSheetState extends State<_CashSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final v = double.tryParse(_amount.text.replaceAll(',', '').trim()) ?? 0;
    if (v <= 0) {
      snack(context, tr('Enter an amount'));
      return;
    }
    final s = Store.I;
    s.addCash(Cash(id: s.newId(), bizId: s.biz!.id, amount: v, isIn: widget.isIn, note: _note.text.trim(), date: _date));
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.isIn ? K.get : K.give;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          sheetHeader(widget.isIn ? tr('Cash in') : tr('Cash out')),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(children: [
              TextField(
                controller: _amount,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: c, fontSize: 26, fontWeight: FontWeight.w700),
                decoration: InputDecoration(hintText: '0', prefixText: '${Store.I.cur.symbol}  '),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _note,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: tr('Note (sales, rent, salary…)'), prefixIcon: Icon(Icons.edit_note_rounded, color: K.primary)),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ActionChip(
                  avatar: Icon(Icons.event_rounded, size: 18, color: K.primary),
                  label: Text(DateFormat('d MMM yyyy').format(_date)),
                  onPressed: () async {
                    final d = await pickDate(context, _date, last: DateTime.now().add(const Duration(days: 1)));
                    if (d != null) setState(() => _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute));
                  },
                ),
              ),
              const SizedBox(height: 14),
              BigButton(tr('Save'), icon: Icons.check_rounded, gradient: widget.isIn ? K.getGrad : K.giveGrad, onTap: _save),
            ]),
          ),
        ]),
      ),
    );
  }
}
