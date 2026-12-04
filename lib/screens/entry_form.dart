import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:path_provider/path_provider.dart';
import '../data/store.dart';
import '../i18n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/pickers.dart';

/// Evaluates "1200+300×2" with normal precedence. Returns null when incomplete.
double? calc(String expr) {
  final toks = <String>[];
  var part = '';
  for (final ch in expr.split('')) {
    if ('+-×÷'.contains(ch)) {
      if (part.isEmpty) return null;
      toks
        ..add(part)
        ..add(ch);
      part = '';
    } else {
      part += ch;
    }
  }
  if (part.isEmpty) {
    if (toks.isEmpty) return null;
    toks.removeLast();
  } else {
    toks.add(part);
  }
  // × and ÷ first
  final pass = <String>[];
  var i = 0;
  while (i < toks.length) {
    final t = toks[i];
    if ((t == '×' || t == '÷') && pass.isNotEmpty) {
      final a = double.tryParse(pass.removeLast()) ?? 0;
      final b = double.tryParse(toks[i + 1]) ?? 0;
      pass.add((t == '×' ? a * b : (b == 0 ? 0 : a / b)).toString());
      i += 2;
    } else {
      pass.add(t);
      i++;
    }
  }
  var r = double.tryParse(pass.first) ?? 0;
  for (var j = 1; j + 1 < pass.length; j += 2) {
    final b = double.tryParse(pass[j + 1]) ?? 0;
    r = pass[j] == '+' ? r + b : r - b;
  }
  return r;
}

/// Add / edit an entry: calculator keypad, gave/got switch, note, date, due date and bill photo
class EntryForm extends StatefulWidget {
  final Party party;
  final bool gave;
  final Entry? edit;
  const EntryForm({super.key, required this.party, required this.gave, this.edit});
  @override
  State<EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<EntryForm> {
  late bool _gave = widget.edit?.gave ?? widget.gave;
  late String _expr = widget.edit == null ? '' : _fmt(widget.edit!.amount);
  late final _note = TextEditingController(text: widget.edit?.note ?? '');
  late DateTime _date = widget.edit?.date ?? DateTime.now();
  late DateTime? _due = widget.edit?.due;
  late String? _photo = widget.edit?.photo;

  static String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  double get _value => calc(_expr) ?? 0;
  bool get _hasOp => _expr.contains(RegExp(r'[+\-×÷]'));

  void _key(String k) {
    HapticFeedback.selectionClick();
    setState(() {
      if (k == 'C') {
        _expr = '';
      } else if (k == '<') {
        if (_expr.isNotEmpty) _expr = _expr.substring(0, _expr.length - 1);
      } else if (k == '=') {
        final v = calc(_expr);
        if (v != null) _expr = _fmt(double.parse(v.toStringAsFixed(2)));
      } else if ('+-×÷'.contains(k)) {
        if (_expr.isEmpty) return;
        if ('+-×÷'.contains(_expr[_expr.length - 1])) _expr = _expr.substring(0, _expr.length - 1);
        _expr += k;
      } else if (k == '.') {
        final last = _expr.split(RegExp(r'[+\-×÷]')).last;
        if (!last.contains('.')) _expr += last.isEmpty ? '0.' : '.';
      } else {
        if (_expr.length < 18) _expr += k;
      }
    });
  }

  Future<void> _pickPhoto(ImageSource src) async {
    try {
      final x = await ImagePicker().pickImage(source: src, maxWidth: 1600, imageQuality: 80);
      if (x == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final d = Directory('${dir.path}/bills');
      if (!d.existsSync()) d.createSync(recursive: true);
      final f = await File(x.path).copy('${d.path}/${DateTime.now().millisecondsSinceEpoch}.jpg');
      setState(() => _photo = f.path);
    } catch (e) {
      if (mounted) snack(context, tr('Could not open the camera or gallery'));
    }
  }

  void _photoSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          sheetHeader(tr('Bill photo')),
          ListTile(
            leading: Icon(Icons.photo_camera_rounded, color: K.primary),
            title: Text(tr('Take photo'), style: TextStyle(color: K.ink)),
            onTap: () {
              Navigator.pop(c);
              _pickPhoto(ImageSource.camera);
            },
          ),
          ListTile(
            leading: Icon(Icons.photo_library_rounded, color: K.primary),
            title: Text(tr('Choose from gallery'), style: TextStyle(color: K.ink)),
            onTap: () {
              Navigator.pop(c);
              _pickPhoto(ImageSource.gallery);
            },
          ),
          if (_photo != null)
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: K.give),
              title: Text(tr('Remove photo'), style: const TextStyle(color: K.give)),
              onTap: () {
                Navigator.pop(c);
                setState(() => _photo = null);
              },
            ),
          const SizedBox(height: 10),
        ]),
      ),
    );
  }

  void _save() {
    final v = _value;
    if (v <= 0) {
      snack(context, tr('Enter an amount'));
      return;
    }
    final s = Store.I;
    final amount = double.parse(v.toStringAsFixed(2));
    if (widget.edit != null) {
      final e = widget.edit!;
      if (e.photo != null && e.photo != _photo) {
        try {
          File(e.photo!).deleteSync();
        } catch (_) {}
      }
      e
        ..amount = amount
        ..gave = _gave
        ..note = _note.text.trim()
        ..date = _date
        ..due = _gave ? _due : null
        ..photo = _photo;
      s.save();
    } else {
      s.addEntry(Entry(
        id: s.newId(),
        partyId: widget.party.id,
        amount: amount,
        gave: _gave,
        note: _note.text.trim(),
        date: _date,
        due: _gave ? _due : null,
        photo: _photo,
      ));
    }
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirm(context, tr('Delete this entry?'), tr('The balance will be updated.'), ok: tr('Delete'));
    if (ok && mounted) {
      Store.I.deleteEntry(widget.edit!);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Store.I;
    final c = _gave ? K.give : K.get;
    final df = DateFormat('d MMM yyyy');
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.party.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (widget.edit != null)
            IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded, color: K.give), tooltip: tr('Delete')),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 12), children: [
            // gave / got switch
            Container(
              height: 50,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: K.card2, borderRadius: BorderRadius.circular(16), border: Border.all(color: K.line)),
              child: Stack(children: [
                AnimatedAlign(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  alignment: _gave ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                  child: FractionallySizedBox(
                    widthFactor: .5,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      decoration: BoxDecoration(gradient: _gave ? K.giveGrad : K.getGrad, borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                Row(children: [
                  _side(true, tr('You gave'), Icons.north_east_rounded),
                  _side(false, tr('You got'), Icons.south_west_rounded),
                ]),
              ]),
            ),
            const SizedBox(height: 16),
            // amount display
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              decoration: BoxDecoration(
                color: c.withValues(alpha: K.dark ? .14 : .07),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: c.withValues(alpha: .35)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Row(children: [
                  Text(s.cur.symbol, style: TextStyle(color: c, fontSize: 20, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      alignment: AlignmentDirectional.centerEnd,
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _expr.isEmpty ? '0' : _expr,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(color: c, fontSize: 38, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ]),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _hasOp ? 1 : 0,
                  child: Text('= ${s.money(_value)}', style: TextStyle(color: K.sub, fontSize: 13)),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: tr('Note (items, bill no., details)'),
                prefixIcon: Icon(Icons.edit_note_rounded, color: K.primary),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _chip(Icons.event_rounded, df.format(_date), () async {
                final d = await pickDate(context, _date, last: DateTime.now().add(const Duration(days: 1)));
                if (d != null) setState(() => _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute));
              }),
              if (_gave)
                _chip(Icons.alarm_rounded, _due == null ? tr('Due date') : '${tr('Due')} ${df.format(_due!)}', () async {
                  final d = await pickDate(context, _due ?? DateTime.now().add(const Duration(days: 7)), first: DateTime.now().subtract(const Duration(days: 365)));
                  if (d != null) setState(() => _due = d);
                }, onClear: _due == null ? null : () => setState(() => _due = null)),
              _chip(Icons.receipt_long_rounded, _photo == null ? tr('Bill photo') : tr('Photo added'), _photoSheet),
            ]),
            if (_photo != null && File(_photo!).existsSync()) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => showPhoto(context, _photo!),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(File(_photo!), height: 120, width: double.infinity, fit: BoxFit.cover),
                ),
              ),
            ],
          ]),
        ),
        _keypad(c),
      ]),
    );
  }

  Widget _side(bool gave, String label, IconData icon) => Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _gave = gave);
          },
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: _gave == gave ? Colors.white : K.sub),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: _gave == gave ? Colors.white : K.sub, fontWeight: FontWeight.w700)),
          ]),
        ),
      );

  Widget _chip(IconData icon, String label, VoidCallback onTap, {VoidCallback? onClear}) => Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: K.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: K.line)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 17, color: K.primary),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: K.ink, fontSize: 12.5, fontWeight: FontWeight.w600)),
            if (onClear != null) ...[
              const SizedBox(width: 4),
              GestureDetector(onTap: onClear, child: Icon(Icons.close_rounded, size: 16, color: K.muted)),
            ],
          ]),
        ),
      );

  Widget _keypad(Color c) {
    const rows = [
      ['7', '8', '9', '÷'],
      ['4', '5', '6', '×'],
      ['1', '2', '3', '-'],
      ['.', '0', '<', '+'],
    ];
    return Container(
      padding: EdgeInsets.fromLTRB(12, 10, 12, 10 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: K.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: K.shadow(.1),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final r in rows)
            Row(children: [for (final k in r) _k(k, c)]),
          Row(children: [
            _k('C', c),
            _k('=', c),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: BigButton(tr('Save'), height: 52, icon: Icons.check_rounded, gradient: _gave ? K.giveGrad : K.getGrad, onTap: _save),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _k(String k, Color c) {
    final op = '+-×÷='.contains(k);
    final special = k == 'C' || k == '<';
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Pressable(
          scale: .92,
          onTap: () => _key(k),
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: op ? c.withValues(alpha: .12) : (special ? K.goldSoft : K.card2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: k == '<'
                ? Icon(Icons.backspace_outlined, color: K.ink, size: 21)
                : Text(k,
                    style: TextStyle(
                      color: op ? c : (special ? (K.dark ? K.gold : K.goldInk) : K.ink),
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    )),
          ),
        ),
      ),
    );
  }
}
