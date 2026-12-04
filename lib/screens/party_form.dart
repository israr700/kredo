import 'package:flutter/material.dart';
import '../data/store.dart';
import '../i18n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import 'party.dart';

/// Add or edit a customer / supplier (with optional opening balance)
class PartyForm extends StatefulWidget {
  final PartyType type;
  final Party? edit;
  const PartyForm({super.key, this.type = PartyType.customer, this.edit});
  @override
  State<PartyForm> createState() => _PartyFormState();
}

class _PartyFormState extends State<PartyForm> {
  late final _name = TextEditingController(text: widget.edit?.name ?? '');
  late final _phone = TextEditingController(text: widget.edit?.phone ?? '');
  final _open = TextEditingController();
  late PartyType _type = widget.edit?.type ?? widget.type;
  bool _theyOwe = true;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _open.dispose();
    super.dispose();
  }

  void _save() {
    final n = _name.text.trim();
    if (n.isEmpty) {
      snack(context, tr('Please enter a name'));
      return;
    }
    final s = Store.I;
    if (widget.edit != null) {
      widget.edit!
        ..name = n
        ..phone = _phone.text.trim()
        ..type = _type;
      s.save();
      Navigator.pop(context);
      return;
    }
    final p = s.addParty(n, _phone.text.trim(), _type);
    final ob = double.tryParse(_open.text.replaceAll(',', '').trim()) ?? 0;
    if (ob > 0) {
      s.addEntry(Entry(id: s.newId(), partyId: p.id, amount: ob, gave: _theyOwe, note: tr('Opening balance')));
    }
    snack(context, '${tr('Added')}: $n');
    Navigator.pushReplacement(context, smooth(PartyScreen(party: p)));
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.edit != null;
    final isC = _type == PartyType.customer;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? tr('Edit details') : (isC ? tr('Add customer') : tr('Add supplier')))),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(22, 8, 22, 30), children: [
          FadeSlide(
            child: Center(
              child: AnimatedBuilder(
                animation: _name,
                builder: (_, __) => Avatar(_name.text.isEmpty ? '?' : _name.text, size: 86),
              ),
            ),
          ),
          const SizedBox(height: 20),
          FadeSlide(
            delay: 60,
            child: Row(children: [
              for (final t in PartyType.values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Pressable(
                      onTap: () => setState(() => _type = t),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: _type == t ? K.primary : K.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _type == t ? K.primary : K.line),
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(t == PartyType.customer ? Icons.person_rounded : Icons.local_shipping_rounded,
                              size: 19, color: _type == t ? Colors.white : K.sub),
                          const SizedBox(width: 6),
                          Text(t == PartyType.customer ? tr('Customer') : tr('Supplier'),
                              style: TextStyle(color: _type == t ? Colors.white : K.sub, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 20),
          FadeSlide(
            delay: 100,
            child: TextField(
              controller: _name,
              autofocus: !isEdit,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: tr('Name'), prefixIcon: Icon(Icons.badge_rounded, color: K.primary)),
            ),
          ),
          const SizedBox(height: 14),
          FadeSlide(
            delay: 140,
            child: TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: tr('Phone number (for reminders)'),
                hintText: '0300 1234567',
                prefixIcon: Icon(Icons.call_rounded, color: K.primary),
              ),
            ),
          ),
          if (!isEdit) ...[
            const SizedBox(height: 22),
            FadeSlide(
              delay: 180,
              child: CardBox(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Opening balance (optional)'), style: TextStyle(fontWeight: FontWeight.w700, color: K.ink)),
                  const SizedBox(height: 4),
                  Text(tr('Money already pending before you started using Kredo'), style: TextStyle(color: K.sub, fontSize: 12.5)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _open,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(hintText: '0', prefixText: '${Store.I.cur.symbol}  '),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    _owe(true, isC ? tr('They owe me') : tr('Supplier owes me'), K.get),
                    const SizedBox(width: 8),
                    _owe(false, tr('I owe them'), K.give),
                  ]),
                ]),
              ),
            ),
          ],
          const SizedBox(height: 28),
          FadeSlide(delay: 220, child: BigButton(isEdit ? tr('Save changes') : tr('Save'), icon: Icons.check_rounded, onTap: _save)),
        ]),
      ),
    );
  }

  Widget _owe(bool v, String label, Color c) => Expanded(
        child: Pressable(
          onTap: () => setState(() => _theyOwe = v),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
            decoration: BoxDecoration(
              color: _theyOwe == v ? c.withValues(alpha: .14) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _theyOwe == v ? c : K.line),
            ),
            child: Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(color: _theyOwe == v ? c : K.sub, fontWeight: FontWeight.w600, fontSize: 12.5)),
          ),
        ),
      );
}
