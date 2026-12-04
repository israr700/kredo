import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';
import 'currencies.dart';

enum PartyType { customer, supplier }

class Business {
  final String id;
  String name;
  String owner;
  String currency;
  String phone;
  Business({required this.id, required this.name, this.owner = '', this.currency = 'PKR', this.phone = ''});
  Map<String, dynamic> toJson() => {'id': id, 'n': name, 'o': owner, 'c': currency, 'p': phone};
  static Business fromJson(Map<String, dynamic> j) =>
      Business(id: j['id'], name: j['n'] ?? '', owner: j['o'] ?? '', currency: j['c'] ?? 'PKR', phone: j['p'] ?? '');
}

class Party {
  final String id;
  final String bizId;
  String name;
  String phone;
  PartyType type;
  final DateTime created;
  Party({required this.id, required this.bizId, required this.name, this.phone = '', required this.type, DateTime? created})
      : created = created ?? DateTime.now();

  Map<String, dynamic> toJson() => {'id': id, 'b': bizId, 'n': name, 'p': phone, 't': type.name, 'c': created.millisecondsSinceEpoch};
  static Party fromJson(Map<String, dynamic> j, String fallbackBiz) => Party(
        id: j['id'],
        bizId: j['b'] ?? fallbackBiz,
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
  DateTime? due;
  String? photo;
  Entry({required this.id, required this.partyId, required this.amount, required this.gave, this.note = '', DateTime? date, this.due, this.photo})
      : date = date ?? DateTime.now();

  double get signed => gave ? amount : -amount;

  Map<String, dynamic> toJson() => {
        'id': id,
        'p': partyId,
        'a': amount,
        'g': gave,
        'n': note,
        'd': date.millisecondsSinceEpoch,
        if (due != null) 'u': due!.millisecondsSinceEpoch,
        if (photo != null) 'f': photo,
      };
  static Entry fromJson(Map<String, dynamic> j) => Entry(
        id: j['id'],
        partyId: j['p'],
        amount: (j['a'] as num).toDouble(),
        gave: j['g'] == true,
        note: j['n'] ?? '',
        date: DateTime.fromMillisecondsSinceEpoch(j['d'] ?? 0),
        due: j['u'] == null ? null : DateTime.fromMillisecondsSinceEpoch(j['u']),
        photo: j['f'],
      );
}

/// Cashbook line (cash in hand)
class Cash {
  final String id;
  final String bizId;
  double amount;
  bool isIn;
  String note;
  DateTime date;
  Cash({required this.id, required this.bizId, required this.amount, required this.isIn, this.note = '', DateTime? date})
      : date = date ?? DateTime.now();
  Map<String, dynamic> toJson() => {'id': id, 'b': bizId, 'a': amount, 'i': isIn, 'n': note, 'd': date.millisecondsSinceEpoch};
  static Cash fromJson(Map<String, dynamic> j) => Cash(
        id: j['id'],
        bizId: j['b'],
        amount: (j['a'] as num).toDouble(),
        isIn: j['i'] == true,
        note: j['n'] ?? '',
        date: DateTime.fromMillisecondsSinceEpoch(j['d'] ?? 0),
      );
}

/// All app data, saved on the phone (shared_preferences, JSON)
class Store extends ChangeNotifier {
  static final Store I = Store._();
  Store._();

  late SharedPreferences _p;
  bool loaded = false;

  // settings
  bool onboarded = false;
  String lang = 'en';
  bool dark = false;
  String pin = '';
  bool bio = false;

  // data
  final List<Business> businesses = [];
  String bizId = '';
  final List<Party> allParties = [];
  final List<Entry> allEntries = [];
  final List<Cash> allCash = [];

  int _n = 0;
  String newId() => '${DateTime.now().microsecondsSinceEpoch}${_n++}';

  Business? get biz => businesses.where((b) => b.id == bizId).firstOrNull ?? businesses.firstOrNull;
  bool get hasBusiness => biz != null;
  Currency get cur => currencyOf(biz?.currency ?? 'PKR');

  Future<void> load() async {
    if (loaded) return;
    _p = await SharedPreferences.getInstance();
    onboarded = _p.getBool('onboarded') ?? false;
    lang = _p.getString('lang') ?? 'en';
    dark = _p.getBool('dark') ?? false;
    pin = _p.getString('pin') ?? '';
    bio = _p.getBool('bio') ?? false;
    K.dark = dark;
    try {
      businesses
        ..clear()
        ..addAll(((jsonDecode(_p.getString('bizs') ?? '[]')) as List).map((e) => Business.fromJson(Map<String, dynamic>.from(e))));
      // v1 (step 1) stored a single business
      final oldName = _p.getString('business') ?? '';
      if (businesses.isEmpty && oldName.isNotEmpty) {
        businesses.add(Business(
            id: 'b1', name: oldName, owner: _p.getString('owner') ?? '', currency: _p.getString('currency') ?? 'PKR'));
      }
      bizId = _p.getString('biz') ?? (businesses.isEmpty ? '' : businesses.first.id);
      final fb = businesses.isEmpty ? '' : businesses.first.id;
      allParties
        ..clear()
        ..addAll(((jsonDecode(_p.getString('parties') ?? '[]')) as List).map((e) => Party.fromJson(Map<String, dynamic>.from(e), fb)));
      allEntries
        ..clear()
        ..addAll(((jsonDecode(_p.getString('entries') ?? '[]')) as List).map((e) => Entry.fromJson(Map<String, dynamic>.from(e))));
      allCash
        ..clear()
        ..addAll(((jsonDecode(_p.getString('cash') ?? '[]')) as List).map((e) => Cash.fromJson(Map<String, dynamic>.from(e))));
    } catch (_) {}
    loaded = true;
  }

  Future<void> save() async {
    await _p.setBool('onboarded', onboarded);
    await _p.setString('lang', lang);
    await _p.setBool('dark', dark);
    await _p.setString('pin', pin);
    await _p.setBool('bio', bio);
    await _p.setString('bizs', jsonEncode(businesses.map((e) => e.toJson()).toList()));
    await _p.setString('biz', bizId);
    await _p.setString('parties', jsonEncode(allParties.map((e) => e.toJson()).toList()));
    await _p.setString('entries', jsonEncode(allEntries.map((e) => e.toJson()).toList()));
    await _p.setString('cash', jsonEncode(allCash.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  void refresh() => notifyListeners();

  void setDark(bool v) {
    dark = v;
    K.dark = v;
    save();
  }

  // ── Businesses ──
  Business addBusiness(String name, {String owner = '', String currency = 'PKR', String phone = ''}) {
    final b = Business(id: newId(), name: name, owner: owner, currency: currency, phone: phone);
    businesses.add(b);
    bizId = b.id;
    save();
    return b;
  }

  void switchBusiness(String id) {
    bizId = id;
    save();
  }

  void deleteBusiness(String id) {
    final pids = allParties.where((p) => p.bizId == id).map((p) => p.id).toSet();
    for (final e in allEntries.where((e) => pids.contains(e.partyId))) {
      _deletePhoto(e.photo);
    }
    allEntries.removeWhere((e) => pids.contains(e.partyId));
    allParties.removeWhere((p) => p.bizId == id);
    allCash.removeWhere((c) => c.bizId == id);
    businesses.removeWhere((b) => b.id == id);
    if (bizId == id) bizId = businesses.isEmpty ? '' : businesses.first.id;
    save();
  }

  // ── Parties (current business) ──
  List<Party> get parties => allParties.where((p) => p.bizId == biz?.id).toList();
  List<Party> partiesOf(PartyType t) => parties.where((p) => p.type == t).toList();
  Party? party(String id) => allParties.where((p) => p.id == id).firstOrNull;

  Party addParty(String name, String phone, PartyType type) {
    final p = Party(id: newId(), bizId: biz!.id, name: name, phone: phone, type: type);
    allParties.add(p);
    save();
    return p;
  }

  void deleteParty(Party p) {
    for (final e in allEntries.where((e) => e.partyId == p.id)) {
      _deletePhoto(e.photo);
    }
    allEntries.removeWhere((e) => e.partyId == p.id);
    allParties.remove(p);
    save();
  }

  // ── Entries ──
  List<Entry> get entries {
    final ids = parties.map((p) => p.id).toSet();
    return allEntries.where((e) => ids.contains(e.partyId)).toList();
  }

  /// Entries of one party, oldest first
  List<Entry> entriesOf(String partyId) => allEntries.where((e) => e.partyId == partyId).toList()..sort((a, b) => a.date.compareTo(b.date));

  void addEntry(Entry e) {
    allEntries.add(e);
    save();
  }

  void deleteEntry(Entry e) {
    _deletePhoto(e.photo);
    allEntries.remove(e);
    save();
  }

  void _deletePhoto(String? path) {
    if (path == null) return;
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }

  // ── Cash ──
  List<Cash> get cash => allCash.where((c) => c.bizId == biz?.id).toList()..sort((a, b) => b.date.compareTo(a.date));
  double get cashInHand => cash.fold(0.0, (a, c) => a + (c.isIn ? c.amount : -c.amount));
  void addCash(Cash c) {
    allCash.add(c);
    save();
  }

  void deleteCash(Cash c) {
    allCash.remove(c);
    save();
  }

  // ── Numbers ──
  double balanceOf(String partyId) => allEntries.where((e) => e.partyId == partyId).fold(0.0, (a, e) => a + e.signed);

  double totalGet([PartyType? t]) =>
      (t == null ? parties : partiesOf(t)).map((p) => balanceOf(p.id)).where((b) => b > 0).fold(0.0, (a, b) => a + b);
  double totalGive([PartyType? t]) =>
      (t == null ? parties : partiesOf(t)).map((p) => balanceOf(p.id)).where((b) => b < 0).fold(0.0, (a, b) => a - b);

  DateTime? lastActivity(String partyId) {
    DateTime? last;
    for (final e in allEntries) {
      if (e.partyId == partyId && (last == null || e.date.isAfter(last))) last = e.date;
    }
    return last;
  }

  List<Entry> recent([int n = 6]) {
    final l = entries..sort((a, b) => b.date.compareTo(a.date));
    return l.take(n).toList();
  }

  /// Entries with a due date whose party still owes money, soonest first
  List<Entry> get dues {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day).add(const Duration(days: 3));
    final l = entries.where((e) => e.due != null && e.gave && balanceOf(e.partyId) > 0 && e.due!.isBefore(end)).toList()
      ..sort((a, b) => a.due!.compareTo(b.due!));
    return l;
  }

  /// gave / got per day between [from] and [to] (inclusive days)
  List<(DateTime day, double gave, double got)> daily(DateTime from, DateTime to) {
    final out = <(DateTime, double, double)>[];
    var d = DateTime(from.year, from.month, from.day);
    final last = DateTime(to.year, to.month, to.day);
    final es = entries;
    while (!d.isAfter(last)) {
      final day = es.where((e) => e.date.year == d.year && e.date.month == d.month && e.date.day == d.day);
      out.add((
        d,
        day.where((e) => e.gave).fold(0.0, (a, e) => a + e.amount),
        day.where((e) => !e.gave).fold(0.0, (a, e) => a + e.amount),
      ));
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return out;
  }

  String money(double v, {bool sign = false}) {
    final f = NumberFormat('#,##0.##', 'en');
    final s = '${cur.symbol} ${f.format(v.abs())}';
    if (!sign) return s;
    return v < 0 ? '- $s' : s;
  }

  // ── Backup ──
  Map<String, dynamic> exportAll() => {
        'app': 'kredo',
        'v': 2,
        'at': DateTime.now().toIso8601String(),
        'bizs': businesses.map((e) => e.toJson()).toList(),
        'biz': bizId,
        'parties': allParties.map((e) => e.toJson()).toList(),
        'entries': allEntries.map((e) => {...e.toJson()}..remove('f')).toList(),
        'cash': allCash.map((e) => e.toJson()).toList(),
      };

  /// Replaces all data with a backup. Returns false if the file is not a Kredo backup.
  bool importAll(String text) {
    try {
      final j = jsonDecode(text);
      if (j is! Map || j['app'] != 'kredo') return false;
      final bs = (j['bizs'] as List).map((e) => Business.fromJson(Map<String, dynamic>.from(e))).toList();
      if (bs.isEmpty) return false;
      final fb = bs.first.id;
      final ps = (j['parties'] as List).map((e) => Party.fromJson(Map<String, dynamic>.from(e), fb)).toList();
      final es = (j['entries'] as List).map((e) => Entry.fromJson(Map<String, dynamic>.from(e))).toList();
      final cs = ((j['cash'] ?? []) as List).map((e) => Cash.fromJson(Map<String, dynamic>.from(e))).toList();
      businesses
        ..clear()
        ..addAll(bs);
      allParties
        ..clear()
        ..addAll(ps);
      allEntries
        ..clear()
        ..addAll(es);
      allCash
        ..clear()
        ..addAll(cs);
      bizId = (j['biz'] ?? fb).toString();
      save();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Demo data ──
  Future<void> loadDemo() async {
    final b = biz;
    if (b == null) return;
    final r = Random(7);
    const names = ['Ali Traders', 'Sara Khan', 'Bilal Store', 'Ahmed Raza', 'Fatima Boutique', 'Usman Electric'];
    const sup = ['Metro Wholesale', 'City Milk Supply'];
    const notes = ['Grocery', 'Monthly items', 'Cash payment', 'Bank transfer', 'Sugar & oil', ''];
    final now = DateTime.now();
    for (final nm in names) {
      final p = Party(id: newId(), bizId: b.id, name: nm, phone: '', type: PartyType.customer);
      allParties.add(p);
      for (var i = 0; i < 4; i++) {
        final gave = r.nextDouble() < .62;
        allEntries.add(Entry(
          id: newId(),
          partyId: p.id,
          amount: (r.nextInt(40) + 2) * 250,
          gave: gave,
          note: notes[r.nextInt(notes.length)],
          date: now.subtract(Duration(days: r.nextInt(7), hours: r.nextInt(20))),
          due: gave && i == 0 ? now.add(Duration(days: r.nextInt(5) - 2)) : null,
        ));
      }
    }
    for (final nm in sup) {
      final p = Party(id: newId(), bizId: b.id, name: nm, type: PartyType.supplier);
      allParties.add(p);
      allEntries.add(Entry(id: newId(), partyId: p.id, amount: (r.nextInt(30) + 10) * 500, gave: false, note: 'Stock', date: now.subtract(Duration(days: r.nextInt(6)))));
    }
    for (var i = 0; i < 6; i++) {
      allCash.add(Cash(id: newId(), bizId: b.id, amount: (r.nextInt(20) + 1) * 500, isIn: i % 3 != 2, note: i % 3 == 2 ? 'Shop expense' : 'Sales', date: now.subtract(Duration(days: i ~/ 2, hours: i))));
    }
    await save();
  }

  Future<void> clearBusinessData() async {
    final b = biz;
    if (b == null) return;
    final pids = allParties.where((p) => p.bizId == b.id).map((p) => p.id).toSet();
    for (final e in allEntries.where((e) => pids.contains(e.partyId))) {
      _deletePhoto(e.photo);
    }
    allEntries.removeWhere((e) => pids.contains(e.partyId));
    allParties.removeWhere((p) => p.bizId == b.id);
    allCash.removeWhere((c) => c.bizId == b.id);
    await save();
  }
}
