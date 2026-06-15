import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

class FinanzaService {
  final CollectionReference _collection =
      FirebaseFirestore.instance.collection('finances');

  Stream<List<FinanceRecord>> getFinanceRecords() {
    return _collection.orderBy('date', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return FinanceRecord.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Future<void> addFinanceRecord(FinanceRecord record) async {
    await _collection.doc(record.id).set(record.toMap());
  }

  Future<void> updateFinanceRecord(FinanceRecord record) async {
    await _collection.doc(record.id).update(record.toMap());
  }

  Future<void> deleteFinanceRecord(String id) async {
    await _collection.doc(id).delete();
  }

  // Resumen: ingresos totales, gastos totales, balance
  Future<Map<String, double>> getSummary(DateTime start, DateTime end) async {
    final query = await _collection
        .where('date', isGreaterThanOrEqualTo: start)
        .where('date', isLessThanOrEqualTo: end)
        .get();

    double ingresos = 0;
    double gastos = 0;
    for (var doc in query.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final amount = (data['amount'] ?? 0.0).toDouble();
      if (data['type'] == 'income') {
        ingresos += amount;
      } else {
        gastos += amount;
      }
    }
    return {'ingresos': ingresos, 'gastos': gastos, 'balance': ingresos - gastos};
  }
}