import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

// ─── ProduccionService ───────────────────────────────────────
class ProduccionService {
  final CollectionReference _col =
      FirebaseFirestore.instance.collection('milk_records');

  Stream<List<MilkRecord>> getMilkRecords() => _col
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => MilkRecord.fromMap(d.id, d.data() as Map<String, dynamic>)).toList());

  Stream<List<MilkRecord>> getMilkRecordsByAnimal(String animalId) => _col
      .where('animalId', isEqualTo: animalId)
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => MilkRecord.fromMap(d.id, d.data() as Map<String, dynamic>)).toList());

  Future<void> addMilkRecord(MilkRecord r) => _col.doc(r.id).set(r.toMap());
  Future<void> updateMilkRecord(MilkRecord r) => _col.doc(r.id).update(r.toMap());
  Future<void> deleteMilkRecord(String id) => _col.doc(id).delete();

  Future<double> getTotalMilkForDate(DateTime date) async {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final q = await _col
        .where('date', isGreaterThanOrEqualTo: start)
        .where('date', isLessThan: end).get();
    double total = 0;
    for (final doc in q.docs) {
      total += ((doc.data() as Map<String, dynamic>)['milkLiters'] ?? 0.0) as num;
    }
    return total;
  }

  Future<List<Map<String, dynamic>>> getDailyTotals({int days = 7}) async {
    final end = DateTime.now();
    final start = end.subtract(Duration(days: days));
    final q = await _col.where('date', isGreaterThanOrEqualTo: start).get();
    final Map<String, double> byDay = {};
    for (final doc in q.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final date = (data['date'] as Timestamp).toDate();
      final key = '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';
      final liters = (data['milkLiters'] ?? 0.0) as num;
      byDay[key] = (byDay[key] ?? 0) + liters.toDouble();
    }
    final result = <Map<String, dynamic>>[];
    for (int i = days - 1; i >= 0; i--) {
      final d = end.subtract(Duration(days: i));
      final key = '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
      result.add({'date': d, 'key': key, 'liters': byDay[key] ?? 0.0});
    }
    return result;
  }
}

// ─── SanidadService ──────────────────────────────────────────
class SanidadService {
  final CollectionReference _col =
      FirebaseFirestore.instance.collection('health_events');

  Stream<List<HealthEvent>> getHealthEvents() => _col
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => HealthEvent.fromMap(d.id, d.data() as Map<String, dynamic>)).toList());

  Stream<List<HealthEvent>> getHealthEventsByAnimal(String animalId) => _col
      .where('animalId', isEqualTo: animalId)
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => HealthEvent.fromMap(d.id, d.data() as Map<String, dynamic>)).toList());

  Future<void> addHealthEvent(HealthEvent e) => _col.doc(e.id).set(e.toMap());
  Future<void> updateHealthEvent(HealthEvent e) => _col.doc(e.id).update(e.toMap());
  Future<void> deleteHealthEvent(String id) => _col.doc(id).delete();

  Future<List<HealthEvent>> getUpcomingVaccines({int days = 7}) async {
    final now = DateTime.now();
    final limit = now.add(Duration(days: days));
    final q = await _col
        .where('eventType', isEqualTo: 'vaccine')
        .where('nextDueDate', isGreaterThanOrEqualTo: now)
        .where('nextDueDate', isLessThanOrEqualTo: limit).get();
    return q.docs.map((d) => HealthEvent.fromMap(d.id, d.data() as Map<String, dynamic>)).toList();
  }
}

// ─── AlimentacionService ─────────────────────────────────────
class AlimentacionService {
  final CollectionReference _col =
      FirebaseFirestore.instance.collection('feeding_records');

  Stream<List<FeedingRecord>> getFeedingRecords() => _col
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => FeedingRecord.fromMap(d.id, d.data() as Map<String, dynamic>)).toList());

  Stream<List<FeedingRecord>> getFeedingRecordsByAnimal(String animalId) => _col
      .where('animalId', isEqualTo: animalId)
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => FeedingRecord.fromMap(d.id, d.data() as Map<String, dynamic>)).toList());

  Future<void> addFeedingRecord(FeedingRecord r) => _col.doc(r.id).set(r.toMap());
  Future<void> updateFeedingRecord(FeedingRecord r) => _col.doc(r.id).update(r.toMap());
  Future<void> deleteFeedingRecord(String id) => _col.doc(id).delete();

  Future<double> getTotalFeedingCost(DateTime start, DateTime end) async {
    final q = await _col
        .where('date', isGreaterThanOrEqualTo: start)
        .where('date', isLessThanOrEqualTo: end).get();
    double total = 0;
    for (final doc in q.docs) {
      final data = doc.data() as Map<String, dynamic>;
      total += (data['cost'] ?? 0.0) as num;
    }
    return total;
  }
}

// ─── FinanzaService ──────────────────────────────────────────
class FinanzaService {
  final CollectionReference _col =
      FirebaseFirestore.instance.collection('finances');

  Stream<List<FinanceRecord>> getFinanceRecords() => _col
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => FinanceRecord.fromMap(d.id, d.data() as Map<String, dynamic>)).toList());

  Future<void> addFinanceRecord(FinanceRecord r) => _col.doc(r.id).set(r.toMap());
  Future<void> updateFinanceRecord(FinanceRecord r) => _col.doc(r.id).update(r.toMap());
  Future<void> deleteFinanceRecord(String id) => _col.doc(id).delete();

  Future<Map<String, double>> getSummary(DateTime start, DateTime end) async {
    final q = await _col
        .where('date', isGreaterThanOrEqualTo: start)
        .where('date', isLessThanOrEqualTo: end).get();
    double income = 0, expense = 0;
    for (final doc in q.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final amount = (data['amount'] ?? 0.0).toDouble();
      if (data['type'] == 'income') income += amount;
      else expense += amount;
    }
    return {'ingresos': income, 'gastos': expense, 'balance': income - expense};
  }

  Future<List<Map<String, dynamic>>> getMonthlySummary() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month - 5, 1);
    final q = await _col.where('date', isGreaterThanOrEqualTo: start).get();
    final Map<String, Map<String, double>> byMonth = {};
    for (final doc in q.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final date = (data['date'] as Timestamp).toDate();
      final key = '${date.year}-${date.month.toString().padLeft(2,'0')}';
      byMonth.putIfAbsent(key, () => {'income': 0, 'expense': 0});
      final amount = (data['amount'] ?? 0.0).toDouble();
      if (data['type'] == 'income') byMonth[key]!['income'] = (byMonth[key]!['income']! + amount);
      else byMonth[key]!['expense'] = (byMonth[key]!['expense']! + amount);
    }
    final result = <Map<String, dynamic>>[];
    for (int i = 5; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      final key = '${d.year}-${d.month.toString().padLeft(2,'0')}';
      result.add({
        'month': d,
        'key': key,
        'income': byMonth[key]?['income'] ?? 0.0,
        'expense': byMonth[key]?['expense'] ?? 0.0,
      });
    }
    return result;
  }
}