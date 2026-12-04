import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/store.dart';
import '../i18n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import 'cashbook.dart';
import 'home.dart';
import 'parties.dart';
import 'party_form.dart';
import 'reports.dart';
import 'settings.dart';

/// Main frame: 4 tabs with an animated floating nav bar and a centre "add" button
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  static const _icons = [Icons.space_dashboard_rounded, Icons.people_alt_rounded, Icons.insights_rounded, Icons.tune_rounded];
  static const _labels = ['Home', 'Parties', 'Reports', 'Settings'];

  void go(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Store.I,
      builder: (_, __) {
        final pages = [
          HomeTab(onTab: go),
          // not const: a new instance makes each tab rebuild when the data changes
          // ignore: prefer_const_constructors
          PartiesTab(),
          // ignore: prefer_const_constructors
          ReportsTab(),
          // ignore: prefer_const_constructors
          SettingsTab(),
        ];
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (_tab == 0 || K.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
              .copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: K.bg),
          child: Scaffold(
            extendBody: true,
            body: AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              // only the new page is laid out on top, with its own background, so pages never show through each other
              layoutBuilder: (current, previous) => Stack(children: [...previous, if (current != null) current]),
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(position: Tween(begin: const Offset(0, .025), end: Offset.zero).animate(a), child: child),
              ),
              child: KeyedSubtree(key: ValueKey(_tab), child: ColoredBox(color: K.bg, child: SizedBox.expand(child: pages[_tab]))),
            ),
            bottomNavigationBar: _nav(),
          ),
        );
      },
    );
  }

  Widget _nav() {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 12),
      child: Container(
        height: 70,
        decoration: BoxDecoration(
          color: K.emeraldInk,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [BoxShadow(color: K.emeraldInk.withValues(alpha: .35), blurRadius: 26, offset: const Offset(0, 12))],
        ),
        child: Row(children: [
          for (var i = 0; i < 2; i++) _navItem(i),
          _addButton(),
          for (var i = 2; i < 4; i++) _navItem(i),
        ]),
      ),
    );
  }

  Widget _navItem(int i) {
    final sel = _tab == i;
    return Expanded(
      child: Pressable(
        onTap: () {
          HapticFeedback.selectionClick();
          go(i);
        },
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutBack,
            padding: EdgeInsets.symmetric(horizontal: sel ? 16 : 0, vertical: 5),
            decoration: BoxDecoration(color: sel ? K.gold : Colors.transparent, borderRadius: BorderRadius.circular(14)),
            child: Icon(_icons[i], size: 22, color: sel ? K.emeraldInk : Colors.white.withValues(alpha: .6)),
          ),
          const SizedBox(height: 3),
          Text(
            tr(_labels[i]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
              color: sel ? Colors.white : Colors.white.withValues(alpha: .55),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _addButton() => Pressable(
        onTap: () {
          HapticFeedback.mediumImpact();
          showAddSheet(context);
        },
        child: Container(
          width: 56,
          height: 56,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            gradient: K.goldGrad,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: K.gold.withValues(alpha: .45), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: const Icon(Icons.add_rounded, color: K.emeraldInk, size: 30),
        ),
      );
}

/// The "+" menu: add customer, supplier, entry or cash
void showAddSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (c) {
      Widget item(int i, IconData icon, String title, String sub, Color fg, Color bg, VoidCallback onTap) => FadeSlide(
            delay: 60 * i,
            from: const Offset(0, .3),
            child: ListTile(
              onTap: () {
                Navigator.pop(c);
                onTap();
              },
              contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: fg),
              ),
              title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: K.ink)),
              subtitle: Text(sub, style: TextStyle(color: K.sub, fontSize: 12.5)),
              trailing: Icon(Icons.chevron_right_rounded, color: K.muted),
            ),
          );
      return SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          sheetHeader(tr('Add new')),
          item(0, Icons.person_add_alt_1_rounded, tr('Customer'), tr('Someone who buys on credit'), K.primary, K.mintSoft,
              () => Navigator.push(context, smooth(const PartyForm(type: PartyType.customer)))),
          item(1, Icons.local_shipping_rounded, tr('Supplier'), tr('Someone you buy stock from'), K.goldInk, K.goldSoft,
              () => Navigator.push(context, smooth(const PartyForm(type: PartyType.supplier)))),
          item(2, Icons.receipt_long_rounded, tr('Entry'), tr('You gave or you got money'), K.give, K.giveSoft,
              () => pickPartyForEntry(context)),
          item(3, Icons.account_balance_wallet_rounded, tr('Cashbook'), tr('Cash in or cash out'), K.teal, K.tealSoft,
              () => Navigator.push(context, smooth(const CashbookScreen()))),
          const SizedBox(height: 14),
        ]),
      );
    },
  );
}
