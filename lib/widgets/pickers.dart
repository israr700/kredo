import 'package:flutter/material.dart';
import '../data/currencies.dart';
import '../data/store.dart';
import '../i18n.dart';
import '../theme.dart';
import 'common.dart';

Future<String?> pickCurrency(BuildContext context, String selected) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _CurrencySheet(selected: selected),
    );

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
    final q = _q.toLowerCase();
    final list = kCurrencies.where((c) => q.isEmpty || '${c.code} ${c.name} ${c.symbol}'.toLowerCase().contains(q)).toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .8,
      maxChildSize: .94,
      builder: (_, sc) => Column(children: [
        sheetHeader('${tr('Currency')} (${kCurrencies.length})'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: TextField(
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(hintText: tr('Search currency'), prefixIcon: const Icon(Icons.search_rounded)),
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
                title: Text(c.name, style: TextStyle(fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: K.ink)),
                subtitle: Text('${c.code} · ${c.symbol}', style: TextStyle(color: K.sub)),
                trailing: sel ? Icon(Icons.check_circle_rounded, color: K.primary) : null,
              );
            },
          ),
        ),
      ]),
    );
  }
}

Future<void> pickLanguage(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          sheetHeader(tr('Language')),
          for (final (code, name, en) in kLangs)
            ListTile(
              onTap: () {
                Store.I.lang = code;
                Store.I.save();
                Navigator.pop(c);
              },
              leading: CircleAvatar(
                backgroundColor: K.mintSoft,
                child: Text(code.toUpperCase(), style: TextStyle(color: K.primary, fontWeight: FontWeight.w700, fontSize: 13)),
              ),
              title: Text(name, style: TextStyle(fontWeight: FontWeight.w600, color: K.ink)),
              subtitle: Text(en, style: TextStyle(color: K.sub)),
              trailing: Store.I.lang == code ? Icon(Icons.check_circle_rounded, color: K.primary) : null,
            ),
          const SizedBox(height: 12),
        ]),
      ),
    );

Future<DateTime?> pickDate(BuildContext context, DateTime initial, {DateTime? first, DateTime? last}) => showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first ?? DateTime(2000),
      lastDate: last ?? DateTime(2100),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: Theme.of(c).colorScheme.copyWith(primary: K.emerald, onPrimary: Colors.white),
        ),
        child: child!,
      ),
    );
