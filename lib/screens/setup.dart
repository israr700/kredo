import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/currencies.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import 'shell.dart';

/// First-time setup: business name, owner name and currency
class SetupScreen extends StatefulWidget {
  final bool editing;
  const SetupScreen({super.key, this.editing = false});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _biz = TextEditingController(text: Store.I.business);
  final _owner = TextEditingController(text: Store.I.owner);
  String _cur = Store.I.currency;

  @override
  void dispose() {
    _biz.dispose();
    _owner.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final b = _biz.text.trim();
    if (b.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter your business name')));
      return;
    }
    final s = Store.I;
    s.business = b;
    s.owner = _owner.text.trim();
    s.currency = _cur;
    await s.save();
    if (!mounted) return;
    if (widget.editing) {
      Navigator.pop(context);
    } else {
      Navigator.of(context).pushReplacement(smooth(const Shell()));
    }
  }

  Future<void> _pickCurrency() async {
    final c = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: K.cream,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _CurrencySheet(selected: _cur),
    );
    if (c != null) setState(() => _cur = c);
  }

  @override
  Widget build(BuildContext context) {
    final c = currencyOf(_cur);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
      appBar: widget.editing ? AppBar(title: const Text('Business profile', style: TextStyle(fontWeight: FontWeight.w700))) : null,
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 24, 24, 30), children: [
          if (!widget.editing) ...[
            FadeSlide(
              child: Row(children: [
                Image.asset('assets/images/logo.webp', width: 54, height: 54),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Welcome to Kredo', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    Text('Set up your business in 20 seconds', style: TextStyle(color: K.sub)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 30),
          ],
          FadeSlide(delay: 120, child: _label('Business name')),
          FadeSlide(
            delay: 160,
            child: TextField(
              controller: _biz,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'e.g. Ali General Store', prefixIcon: Icon(Icons.storefront_rounded, color: K.emerald)),
            ),
          ),
          const SizedBox(height: 18),
          FadeSlide(delay: 220, child: _label('Your name (optional)')),
          FadeSlide(
            delay: 260,
            child: TextField(
              controller: _owner,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'e.g. Ali Ahmed', prefixIcon: Icon(Icons.person_rounded, color: K.emerald)),
            ),
          ),
          const SizedBox(height: 18),
          FadeSlide(delay: 320, child: _label('Currency')),
          FadeSlide(
            delay: 360,
            child: Pressable(
              onTap: _pickCurrency,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: K.line)),
                child: Row(children: [
                  Text(c.flag, style: const TextStyle(fontSize: 26)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${c.code} · ${c.symbol}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(c.name, style: const TextStyle(color: K.sub, fontSize: 12.5)),
                    ]),
                  ),
                  const Icon(Icons.expand_more_rounded, color: K.sub),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 34),
          FadeSlide(
            delay: 440,
            child: Pressable(
              onTap: _save,
              child: Container(
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(gradient: K.heroGrad, borderRadius: BorderRadius.circular(18), boxShadow: K.shadow(.2)),
                child: Text(widget.editing ? 'Save changes' : 'Start my ledger',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
              ),
            ),
          ),
        ]),
      ),
    ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600, color: K.ink)),
      );
}

class _CurrencySheet extends StatefulWidget {
  final String selected;
  const _CurrencySheet({required this.selected});
  @override
  State<_CurrencySheet> createState() => _CurrencySheetState();
}

class _CurrencySheetState extends State<_CurrencySheet> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final list = kCurrencies
        .where((c) => _q.isEmpty || '${c.code} ${c.name}'.toLowerCase().contains(_q.toLowerCase()))
        .toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .75,
      maxChildSize: .92,
      builder: (_, sc) => Column(children: [
        const SizedBox(height: 10),
        Container(width: 42, height: 5, decoration: BoxDecoration(color: K.line, borderRadius: BorderRadius.circular(4))),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: TextField(
            onChanged: (v) => setState(() => _q = v),
            decoration: const InputDecoration(hintText: 'Search currency', prefixIcon: Icon(Icons.search_rounded)),
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: sc,
            itemCount: list.length,
            itemBuilder: (_, i) {
              final c = list[i];
              final sel = c.code == widget.selected;
              return ListTile(
                onTap: () => Navigator.pop(context, c.code),
                leading: Text(c.flag, style: const TextStyle(fontSize: 26)),
                title: Text(c.name, style: TextStyle(fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
                subtitle: Text('${c.code} · ${c.symbol}'),
                trailing: sel ? const Icon(Icons.check_circle_rounded, color: K.emerald) : null,
              );
            },
          ),
        ),
      ]),
    );
  }
}
