import 'package:flutter/material.dart';
import '../data/currencies.dart';
import '../data/store.dart';
import '../i18n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/pickers.dart';
import 'shell.dart';

/// Create or edit a business (name, owner, phone, currency). First run also picks the language.
class SetupScreen extends StatefulWidget {
  final Business? edit;
  final bool another; // adding a second business from settings
  const SetupScreen({super.key, this.edit, this.another = false});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late final _biz = TextEditingController(text: widget.edit?.name ?? '');
  late final _owner = TextEditingController(text: widget.edit?.owner ?? (widget.another ? Store.I.biz?.owner ?? '' : ''));
  late final _phone = TextEditingController(text: widget.edit?.phone ?? '');
  late String _cur = widget.edit?.currency ?? Store.I.biz?.currency ?? 'PKR';

  bool get _first => widget.edit == null && !widget.another;

  @override
  void dispose() {
    _biz.dispose();
    _owner.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final b = _biz.text.trim();
    if (b.isEmpty) {
      snack(context, tr('Please enter your business name'));
      return;
    }
    final s = Store.I;
    if (widget.edit != null) {
      widget.edit!
        ..name = b
        ..owner = _owner.text.trim()
        ..phone = _phone.text.trim()
        ..currency = _cur;
      await s.save();
    } else {
      s.addBusiness(b, owner: _owner.text.trim(), currency: _cur, phone: _phone.text.trim());
    }
    if (!mounted) return;
    if (_first) {
      Navigator.of(context).pushAndRemoveUntil(smooth(const Shell()), (_) => false);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Store.I,
      builder: (_, __) {
        final c = currencyOf(_cur);
        return Scaffold(
          appBar: _first
              ? null
              : AppBar(title: Text(widget.edit != null ? tr('Business profile') : tr('New business'))),
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 20, 24, 30), children: [
              if (_first) ...[
                FadeSlide(
                  child: Row(children: [
                    Image.asset('assets/images/logo.webp', width: 54, height: 54),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tr('Welcome to Kredo'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: K.ink)),
                        Text(tr('Set up your business in 20 seconds'), style: TextStyle(color: K.sub)),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 26),
                FadeSlide(delay: 60, child: _label(tr('Language'))),
                FadeSlide(
                  delay: 90,
                  child: _selector(
                    leading: Icon(Icons.translate_rounded, color: K.primary),
                    title: langName(Store.I.lang),
                    sub: tr('Tap to change'),
                    onTap: () => pickLanguage(context),
                  ),
                ),
                const SizedBox(height: 18),
              ],
              FadeSlide(delay: 120, child: _label(tr('Business name'))),
              FadeSlide(
                delay: 160,
                child: TextField(
                  controller: _biz,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                      hintText: tr('e.g. Ali General Store'), prefixIcon: Icon(Icons.storefront_rounded, color: K.primary)),
                ),
              ),
              const SizedBox(height: 18),
              FadeSlide(delay: 200, child: _label(tr('Your name (optional)'))),
              FadeSlide(
                delay: 230,
                child: TextField(
                  controller: _owner,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(hintText: tr('e.g. Ali Ahmed'), prefixIcon: Icon(Icons.person_rounded, color: K.primary)),
                ),
              ),
              const SizedBox(height: 18),
              FadeSlide(delay: 260, child: _label(tr('Business phone (optional)'))),
              FadeSlide(
                delay: 290,
                child: TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(hintText: '+92 300 1234567', prefixIcon: Icon(Icons.call_rounded, color: K.primary)),
                ),
              ),
              const SizedBox(height: 18),
              FadeSlide(delay: 320, child: _label(tr('Currency'))),
              FadeSlide(
                delay: 350,
                child: _selector(
                  leading: Text(c.flag, style: const TextStyle(fontSize: 26)),
                  title: '${c.code} · ${c.symbol}',
                  sub: c.name,
                  onTap: () async {
                    final r = await pickCurrency(context, _cur);
                    if (r != null) setState(() => _cur = r);
                  },
                ),
              ),
              const SizedBox(height: 32),
              FadeSlide(
                delay: 420,
                child: BigButton(widget.edit != null ? tr('Save changes') : (_first ? tr('Start my ledger') : tr('Create business')),
                    icon: Icons.check_rounded, onTap: _save),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _selector({required Widget leading, required String title, required String sub, required VoidCallback onTap}) => Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(color: K.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: K.line)),
          child: Row(children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: K.ink)),
                Text(sub, style: TextStyle(color: K.sub, fontSize: 12.5)),
              ]),
            ),
            Icon(Icons.expand_more_rounded, color: K.sub),
          ]),
        ),
      );

  Widget _label(String t) => Padding(
        padding: const EdgeInsetsDirectional.only(bottom: 8, start: 4),
        child: Text(t, style: TextStyle(fontWeight: FontWeight.w600, color: K.ink)),
      );
}
