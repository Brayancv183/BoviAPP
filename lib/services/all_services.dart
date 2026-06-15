import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../models.dart';

final _db = FirebaseFirestore.instance;
final _storage = FirebaseStorage.instance;
String _id() => DateTime.now().millisecondsSinceEpoch.toString();

// ─── Auth ─────────────────────────────────────────────────────
class AuthService {
  final _auth = FirebaseAuth.instance;

  Future<AppUser?> signIn(String email, String password) async {
    try {
      final r = await _auth.signInWithEmailAndPassword(email: email, password: password);
      final u = r.user; if (u == null) return null;
      final doc = await _db.collection('users').doc(u.uid).get();
      if (doc.exists) return AppUser.fromMap(u.uid, doc.data()!);
      final appUser = AppUser(id: u.uid, name: email.split('@')[0], email: email, role: UserRole.trabajador, createdAt: DateTime.now());
      await _db.collection('users').doc(u.uid).set(appUser.toMap());
      return appUser;
    } catch (_) { return null; }
  }

  Future<AppUser?> register(String email, String password, String name, UserRole role) async {
    try {
      final r = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      final u = r.user; if (u == null) return null;
      final appUser = AppUser(id: u.uid, name: name, email: email, role: role, createdAt: DateTime.now());
      await _db.collection('users').doc(u.uid).set(appUser.toMap());
      await u.sendEmailVerification();
      return appUser;
    } catch (_) { return null; }
  }

  Future<void> signOut() => _auth.signOut();
  User? get currentUser => _auth.currentUser;
  Future<void> reloadUser() async => _auth.currentUser?.reload();
  bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;
  Future<void> sendVerification() async => _auth.currentUser?.sendEmailVerification();

  Future<AppUser?> getCurrentUser() async {
    final u = currentUser; if (u == null) return null;
    final doc = await _db.collection('users').doc(u.uid).get();
    return doc.exists ? AppUser.fromMap(u.uid, doc.data()!) : null;
  }

  Stream<List<AppUser>> getAllUsers() => _db.collection('users').snapshots()
      .map((s) => s.docs.map((d) => AppUser.fromMap(d.id, d.data())).toList());

  Future<void> updateUser(AppUser user) => _db.collection('users').doc(user.id).update(user.toMap());
}

// ─── Animal ──────────────────────────────────────────────────
class AnimalService {
  final _col = _db.collection('animals');

  Stream<List<Animal>> getAll() => _col.orderBy('createdAt', descending: true).snapshots()
      .map((s) => s.docs.map((d) => Animal.fromMap(d.id, d.data())).toList());

  Stream<List<Animal>> getActive() => _col.where('status', isEqualTo: 'activo').snapshots()
      .map((s) => s.docs.map((d) => Animal.fromMap(d.id, d.data())).toList());

  Future<Animal?> getById(String id) async {
    final doc = await _col.doc(id).get();
    return doc.exists ? Animal.fromMap(id, doc.data()!) : null;
  }

  Future<String?> uploadPhoto(String animalId, File file) async {
    try {
      final ext = file.path.split('.').last;
      final ref = _storage.ref().child('animals/$animalId/photo.$ext');
      final task = await ref.putFile(file);
      return await task.ref.getDownloadURL();
    } catch (_) { return null; }
  }

  Future<String?> pickAndUpload(String animalId, ImageSource source) async {
    final img = await ImagePicker().pickImage(source: source, imageQuality: 80, maxWidth: 1200);
    if (img == null) return null;
    return uploadPhoto(animalId, File(img.path));
  }

  Future<void> save(Animal a, {File? photoFile}) async {
    String? photoUrl = a.photoUrl;
    if (photoFile != null) photoUrl = await uploadPhoto(a.id, photoFile);
    final m = a.toMap(); m['photoUrl'] = photoUrl;
    await _col.doc(a.id).set(m);
  }

  Future<void> update(Animal a, {File? photoFile}) async {
    String? photoUrl = a.photoUrl;
    if (photoFile != null) photoUrl = await uploadPhoto(a.id, photoFile);
    final m = a.toMap(); m['photoUrl'] = photoUrl;
    await _col.doc(a.id).update(m);
  }

  Future<void> delete(String id) async {
    await _col.doc(id).delete();
    try { final l = await _storage.ref().child('animals/$id').listAll(); for (final i in l.items) await i.delete(); } catch (_) {}
  }

  Future<Map<String, int>> statusCounts() async {
    final s = await _col.get();
    final c = <String, int>{'activo':0,'vendido':0,'muerto':0,'secado':0,'hembra':0,'macho':0};
    for (final d in s.docs) {
      final data = d.data();
      final st = data['status'] ?? 'activo';
      final sx = data['sex'] ?? 'hembra';
      c[st] = (c[st] ?? 0) + 1;
      c[sx] = (c[sx] ?? 0) + 1;
    }
    return c;
  }

  Future<double> avgWeight() async {
    final s = await _col.where('status', isEqualTo: 'activo').get();
    if (s.docs.isEmpty) return 0;
    final total = s.docs.fold(0.0, (sum, d) => sum + ((d.data()['weight'] ?? 0.0) as num).toDouble());
    return total / s.docs.length;
  }
}

// ─── Produccion ───────────────────────────────────────────────
class ProduccionService {
  final _col = _db.collection('milk_records');

  Stream<List<MilkRecord>> getAll() => _col.orderBy('date', descending: true).snapshots()
      .map((s) => s.docs.map((d) => MilkRecord.fromMap(d.id, d.data())).toList());

  Stream<List<MilkRecord>> byAnimal(String animalId) => _col
      .where('animalId', isEqualTo: animalId).orderBy('date', descending: true).snapshots()
      .map((s) => s.docs.map((d) => MilkRecord.fromMap(d.id, d.data())).toList());

  Future<void> save(MilkRecord r) => _col.doc(r.id).set(r.toMap());
  Future<void> update(MilkRecord r) => _col.doc(r.id).update(r.toMap());
  Future<void> delete(String id) => _col.doc(id).delete();

Future<double> totalForDate(DateTime date) async {
  final s = DateTime(date.year, date.month, date.day);
  final e = s.add(const Duration(days: 1));
  final q = await _col.where('date', isGreaterThanOrEqualTo: s).where('date', isLessThan: e).get();
  double total = 0.0;
  for (final doc in q.docs) {
    total += (doc.data()['milkLiters'] ?? 0.0) as num;
  }
  return total;
}

  Future<List<Map<String, dynamic>>> dailyTotals({int days = 7}) async {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: days));
    final q = await _col.where('date', isGreaterThanOrEqualTo: start).get();
    final Map<String, double> byDay = {};
    for (final doc in q.docs) {
      final d = doc.data();
      final date = _parseDate(d['date']);
      final key = '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';
      byDay[key] = (byDay[key] ?? 0) + ((d['milkLiters'] ?? 0.0) as num).toDouble();
    }
    final result = <Map<String, dynamic>>[];
    for (int i = days - 1; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final key = '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
      result.add({'date': d, 'key': key, 'liters': byDay[key] ?? 0.0});
    }
    return result;
  }

  Future<Map<String, double>> animalProductionSummary(String animalId, {int days = 30}) async {
    final start = DateTime.now().subtract(Duration(days: days));
    final q = await _col.where('animalId', isEqualTo: animalId).where('date', isGreaterThanOrEqualTo: start).get();
    double total = 0; int count = 0;
    for (final doc in q.docs) { total += ((doc.data()['milkLiters'] ?? 0) as num).toDouble(); count++; }
    return {'total': total, 'avg': count > 0 ? total / count : 0, 'days': count.toDouble()};
  }
}

// ─── Sanidad ──────────────────────────────────────────────────
class SanidadService {
  final _col = _db.collection('health_events');

  Stream<List<HealthEvent>> getAll() => _col.orderBy('date', descending: true).snapshots()
      .map((s) => s.docs.map((d) => HealthEvent.fromMap(d.id, d.data())).toList());

  Stream<List<HealthEvent>> byAnimal(String animalId) => _col
      .where('animalId', isEqualTo: animalId).orderBy('date', descending: true).snapshots()
      .map((s) => s.docs.map((d) => HealthEvent.fromMap(d.id, d.data())).toList());

  Future<void> save(HealthEvent e) => _col.doc(e.id).set(e.toMap());
  Future<void> update(HealthEvent e) => _col.doc(e.id).update(e.toMap());
  Future<void> delete(String id) => _col.doc(id).delete();

  Future<List<HealthEvent>> upcomingVaccines({int days = 14}) async {
    final now = DateTime.now();
    final limit = now.add(Duration(days: days));
    final q = await _col.where('eventType', isEqualTo: 'vaccine')
        .where('nextDueDate', isGreaterThanOrEqualTo: now)
        .where('nextDueDate', isLessThanOrEqualTo: limit).get();
    return q.docs.map((d) => HealthEvent.fromMap(d.id, d.data())).toList()
      ..sort((a, b) => a.daysUntilNext.compareTo(b.daysUntilNext));
  }

  Future<double> totalCostPeriod(DateTime start, DateTime end) async {
    final q = await _col.where('date', isGreaterThanOrEqualTo: start).where('date', isLessThanOrEqualTo: end).get();
    double total = 0.0;
    for (final doc in q.docs) {
      total += (doc.data()['cost'] ?? 0) as num;
    }
    return total;
  }

  Future<Map<String, int>> typeCounts() async {
    final s = await _col.get();
    final c = <String, int>{'vaccine': 0, 'disease': 0, 'treatment': 0};
    for (final d in s.docs) { final t = d.data()['eventType'] ?? 'vaccine'; c[t] = (c[t] ?? 0) + 1; }
    return c;
  }
}

// ─── Alimentacion ────────────────────────────────────────────
class AlimentacionService {
  final _col = _db.collection('feeding_records');

  Stream<List<FeedingRecord>> getAll() => _col.orderBy('date', descending: true).snapshots()
      .map((s) => s.docs.map((d) => FeedingRecord.fromMap(d.id, d.data())).toList());

  Stream<List<FeedingRecord>> byAnimal(String animalId) => _col
      .where('animalId', isEqualTo: animalId).orderBy('date', descending: true).snapshots()
      .map((s) => s.docs.map((d) => FeedingRecord.fromMap(d.id, d.data())).toList());

  Future<void> save(FeedingRecord r) => _col.doc(r.id).set(r.toMap());
  Future<void> delete(String id) => _col.doc(id).delete();

  Future<double> totalCostPeriod(DateTime start, DateTime end) async {
    final q = await _col.where('date', isGreaterThanOrEqualTo: start).where('date', isLessThanOrEqualTo: end).get();
    double total = 0.0;
    for (final doc in q.docs) {
      total += (doc.data()['cost'] ?? 0) as num;
    }
    return total;
  }

  Future<List<Map<String,dynamic>>> feedTypeBreakdown(DateTime start, DateTime end) async {
    final q = await _col.where('date', isGreaterThanOrEqualTo: start).where('date', isLessThanOrEqualTo: end).get();
    final Map<String, double> byType = {};
    for (final d in q.docs) {
      final t = d.data()['feedType'] ?? 'Otro';
      byType[t] = (byType[t] ?? 0) + ((d.data()['cost'] ?? 0) as num).toDouble();
    }
    return byType.entries.map((e) => {'type': e.key, 'cost': e.value}).toList()
      ..sort((a, b) => (b['cost'] as double).compareTo(a['cost'] as double));
  }
}

// ─── Insumos ──────────────────────────────────────────────────
class InsumoService {
  final _col = _db.collection('insumos');

  Stream<List<Insumo>> getAll() => _col.orderBy('name').snapshots()
      .map((s) => s.docs.map((d) => Insumo.fromMap(d.id, d.data())).toList());

  Future<void> save(Insumo i) => _col.doc(i.id).set(i.toMap());
  Future<void> update(Insumo i) => _col.doc(i.id).update(i.toMap());
  Future<void> delete(String id) => _col.doc(id).delete();

  Future<void> adjustQuantity(String id, double delta) async {
    await _col.doc(id).update({'quantity': FieldValue.increment(delta)});
  }
}

// ─── Potreros ────────────────────────────────────────────────
class PotreroService {
  final _col = _db.collection('potreros');

  Stream<List<Potrero>> getAll() => _col.snapshots()
      .map((s) => s.docs.map((d) => Potrero.fromMap(d.id, d.data())).toList());

  Future<void> save(Potrero p) => _col.doc(p.id).set(p.toMap());
  Future<void> update(Potrero p) => _col.doc(p.id).update(p.toMap());
  Future<void> delete(String id) => _col.doc(id).delete();

  Future<void> rotar(String id, String newStatus) async {
    await _col.doc(id).update({'status': newStatus, 'lastRotation': DateTime.now(), 'animalesActuales': 0});
  }
}

// ─── Reproduccion ────────────────────────────────────────────
class ReproduccionService {
  final _col = _db.collection('reproduccion_events');

  Stream<List<ReproduccionEvent>> getAll() => _col.orderBy('date', descending: true).snapshots()
      .map((s) => s.docs.map((d) => ReproduccionEvent.fromMap(d.id, d.data())).toList());

  Stream<List<ReproduccionEvent>> byAnimal(String animalId) => _col
      .where('animalId', isEqualTo: animalId).orderBy('date', descending: true).snapshots()
      .map((s) => s.docs.map((d) => ReproduccionEvent.fromMap(d.id, d.data())).toList());

  Future<void> save(ReproduccionEvent e) => _col.doc(e.id).set(e.toMap());
  Future<void> delete(String id) => _col.doc(id).delete();

  Future<List<ReproduccionEvent>> partosProximos({int days = 30}) async {
    final now = DateTime.now();
    final limit = now.add(Duration(days: days));
    final q = await _col.where('type', isEqualTo: 'inseminacion')
        .where('fechaParto', isGreaterThanOrEqualTo: now)
        .where('fechaParto', isLessThanOrEqualTo: limit).get();
    return q.docs.map((d) => ReproduccionEvent.fromMap(d.id, d.data())).toList();
  }

  Future<Map<String,int>> resumenMes() async {
    final start = DateTime(DateTime.now().year, DateTime.now().month, 1);
    final q = await _col.where('date', isGreaterThanOrEqualTo: start).get();
    final c = <String,int>{'celo':0,'inseminacion':0,'confirmacionPrenez':0,'parto':0,'destete':0};
    for (final d in q.docs) { final t = d.data()['type'] ?? 'celo'; c[t] = (c[t]??0)+1; }
    return c;
  }
}

// ─── Finanzas ────────────────────────────────────────────────
class FinanzaService {
  final _col = _db.collection('finances');

  Stream<List<FinanceRecord>> getAll() => _col.orderBy('date', descending: true).snapshots()
      .map((s) => s.docs.map((d) => FinanceRecord.fromMap(d.id, d.data())).toList());

  Future<void> save(FinanceRecord r) => _col.doc(r.id).set(r.toMap());
  Future<void> update(FinanceRecord r) => _col.doc(r.id).update(r.toMap());
  Future<void> delete(String id) => _col.doc(id).delete();

  Future<Map<String, double>> summary(DateTime start, DateTime end) async {
    final q = await _col.where('date', isGreaterThanOrEqualTo: start).where('date', isLessThanOrEqualTo: end).get();
    double income = 0, expense = 0;
    for (final doc in q.docs) {
      final d = doc.data();
      final amount = ((d['amount'] ?? 0) as num).toDouble();
      if (d['type'] == 'income') income += amount; else expense += amount;
    }
    return {'ingresos': income, 'gastos': expense, 'balance': income - expense};
  }

  Future<List<Map<String, dynamic>>> monthlySummary({int months = 6}) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month - (months - 1), 1);
    final q = await _col.where('date', isGreaterThanOrEqualTo: start).get();
    final Map<String, Map<String, double>> byMonth = {};
    for (final doc in q.docs) {
      final d = doc.data();
      final date = _parseDate(d['date']);
      final key = '${date.year}-${date.month.toString().padLeft(2,'0')}';
      byMonth[key] ??= {'income': 0, 'expense': 0};
      final amount = ((d['amount'] ?? 0) as num).toDouble();
      if (d['type'] == 'income') byMonth[key]!['income'] = byMonth[key]!['income']! + amount;
      else byMonth[key]!['expense'] = byMonth[key]!['expense']! + amount;
    }
    final result = <Map<String, dynamic>>[];
    for (int i = months - 1; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      final key = '${d.year}-${d.month.toString().padLeft(2,'0')}';
      result.add({'month': d, 'key': key, 'income': byMonth[key]?['income'] ?? 0.0, 'expense': byMonth[key]?['expense'] ?? 0.0});
    }
    return result;
  }

  Future<Map<String, double>> categoryBreakdown(DateTime start, DateTime end, TransactionType type) async {
    final q = await _col.where('date', isGreaterThanOrEqualTo: start).where('date', isLessThanOrEqualTo: end)
        .where('type', isEqualTo: type.name).get();
    final Map<String, double> byCategory = {};
    for (final doc in q.docs) {
      final d = doc.data();
      final cat = d['category'] ?? 'otros';
      byCategory[cat] = (byCategory[cat] ?? 0) + ((d['amount'] ?? 0) as num).toDouble();
    }
    return byCategory;
  }
}

// helper
DateTime _parseDate(dynamic v) {
  if (v == null) return DateTime.now();
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  if (v is String) { try { return DateTime.parse(v); } catch (_) {} }
  return DateTime.now();
}
