import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';
import 'currencies.dart';

enum PartyType { customer, supplier }

class Party {
  final String id;
  String name;
  String phone;
  final PartyType type;
  final DateTime created;
  Party({required this.id, required this.name, this.phone = '', required this.type, DateTime? created})
      : created = created ?? DateTime.now();

  Map<String, dynamic> toJson() => {'id': id, 'n': name, 'p': phone, 't': type.name, 'c': created.millisecondsSinceEpoch};
  static Party fromJson(Map<String, dynamic> j) => Party(
        id: j['id'],
        name: j['n'] ?? '',
        phone: j['p'] ?? '',
        type: j['t'] == 'supplier' ? PartyType.supplier : PartyType.customer,
        created: DateTime.fromMillisecondsSinceEpoch(j['c'] ?? 0),
      );
}

/// One ledger line. gave = true: you gave money/goods (they owe you more).
class Entry {
  final String id;
  final String partyId;
  double amount;
  bool gave;
  String note;
  DateTime date;
  Entry({required this.id, required this.partyId, required this.amount, required this.gave, this.note = '', DateTime? date})
      : date = date ?? DateTime.now();

  double get signed => gave ? amount : -amount;

  Map<String, dynamic> toJson() => {'id': id, 'p': partyId, 'a': amount, 'g': gave, 'n': note, 'd': date.millisecondsSinceEpoch};
  static Entry fromJson(Map<String, dynamic> j) => Entry(
        id: j['id'],
        partyId: j['p'],
        amount: (j['a'] as num).toDouble(),
        gave: j['g'] == true,
        note: j['n'] ?? '',
        date: DateTime.fromMillisecondsSinceEpoch(j['d'] ?? 0),
      );
}

/// All app data, saved on the phone (shared_preferences, JSON)
class Store extends ChangeNotifier {
  static final Store I = Store._();
  Store._();

  late SharedPreferences _p;
  bool onboarded = false;
  String business = '';
  String owner = '';
  String currency = 'PKR';
  final List<Party> parties = [];
  final List<Entry> entries = [];

  Currency get cur => currencyOf(currency);

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    onboarded = _p.getBool('onboarded') ?? false;
    business = _p.getString('business') ?? '';
    owner = _p.getString('owner') ?? '';
    currency = _p.getString('currency') ?? 'PKR';
    try {
      parties
        ..clear()
        ..addAll(((jsonDecode(_p.getString('parties') ?? '[]')) as List).map((e) => Party.fromJson(Map<String, dynamic>.from(e))));
      entries
        ..clear()
        ..addAll(((jsonDecode(_p.getString('entries') ?? '[]')) as List).map((e) => Entry.fromJson(Map<String, dynamic>.from(e))));
    } catch (_) {}
  }

  Future<void> save() async {
    await _p.setBool('onboarded', onboarded);
    await _p.setString('business', business);
    await _p.setString('owner', owner);
    await _p.setString('currency', currency);
    await _p.setString('parties', jsonEncode(parties.map((e) => e.toJson()).toList()));
    await _p.setString('entries', jsonEncode(entries.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  // ── Numbers ──
  double balanceOf(String partyId) => entries.where((e) => e.partyId == partyId).fold(0.0, (a, e) => a + e.signed);

  /// Total you will get (sum of positive balances)
  double get toGet => parties.map((p) => balanceOf(p.id)).where((b) => b > 0).fold(0.0, (a, b) => a + b);

  /// Total you will give (sum of negative balances, as a positive number)
  double get toGive => parties.map((p) => balanceOf(p.id)).where((b) => b < 0).fold(0.0, (a, b) => a - b);

  DateTime? lastActivity(String partyId) {
    final l = entries.where((e) => e.partyId == partyId).map((e) => e.date).toList();
    if (l.isEmpty) return null;
    l.sort();
    return l.last;
  }

  List<Entry> get recent {
    final l = [...entries]..sort((a, b) => b.date.compareTo(a.date));
    return l.take(6).toList();
  }

  Party? party(String id) => parties.where((p) => p.id == id).firstOrNull;

  /// Money in (got) and out (gave) per day for the last 7 days, oldest first
  List<(double gave, double got)> week() {
    final now = DateTime.now();
    final days = List.generate(7, (i) => DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i)));
    return days.map((d) {
      final es = entries.where((e) => e.date.year == d.year && e.date.month == d.month && e.date.day == d.day);
      final gave = es.where((e) => e.gave).fold(0.0, (a, e) => a + e.amount);
      final got = es.where((e) => !e.gave).fold(0.0, (a, e) => a + e.amount);
      return (gave, got);
    }).toList();
  }

  String money(double v, {bool sign = false}) {
    final f = NumberFormat('#,##0.##', 'en');
    final s = '${cur.symbol} ${f.format(v.abs())}';
    if (!sign) return s;
    return v < 0 ? '- $s' : s;
  }

  // ── Demo data (lets you see the dashboard before step 2 adds the forms) ──
  Future<void> loadDemo() async {
    final r = Random(7);
    const names = ['Ali Traders', 'Sara Khan', 'Bilal Store', 'Ahmed Raza', 'Fatima Boutique', 'Usman Electric'];
    const sup = ['Metro Wholesale', 'City Milk Supply'];
    final now = DateTime.now();
    var n = 0;
    String id() => '${now.microsecondsSinceEpoch}${n++}';
    for (final nm in names) {
      final p = Party(id: id(), name: nm, phone: '', type: PartyType.customer);
      parties.add(p);
      for (var i = 0; i < 4; i++) {
        entries.add(Entry(
          id: id(),
          partyId: p.id,
          amount: (r.nextInt(40) + 2) * 250,
          gave: r.nextDouble() < .62,
          note: i == 0 ? 'Opening balance' : '',
          date: now.subtract(Duration(days: r.nextInt(7), hours: r.nextInt(20))),
        ));
      }
    }
    for (final nm in sup) {
      final p = Party(id: id(), name: nm, type: PartyType.supplier);
      parties.add(p);
      entries.add(Entry(id: id(), partyId: p.id, amount: (r.nextInt(30) + 10) * 500, gave: false, date: now.subtract(Duration(days: r.nextInt(6)))));
    }
    await save();
  }

  Future<void> clearAll() async {
    parties.clear();
    entries.clear();
    await save();
  }
}
