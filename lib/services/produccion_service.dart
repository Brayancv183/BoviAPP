import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

class ProduccionService {
  final CollectionReference _collection =
      FirebaseFirestore.instance.collection('milk_records');

  Stream<List<MilkRecord>> getMilkRecords() {
    return _collection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return MilkRecord.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Stream<List<MilkRecord>> getMilkRecordsByAnimal(String animalId) {
    return _collection
        .where('animalId', isEqualTo: animalId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return MilkRecord.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Future<void> addMilkRecord(MilkRecord record) async {
    await _collection.doc(record.id).set(record.toMap());
  }

  Future<void> updateMilkRecord(MilkRecord record) async {
    await _collection.doc(record.id).update(record.toMap());
  }

  Future<void> deleteMilkRecord(String id) async {
    await _collection.doc(id).delete();
  }

  // Obtener producción total de un día
  Future<double> getTotalMilkForDate(DateTime date) async {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final query = await _collection
        .where('date', isGreaterThanOrEqualTo: start)
        .where('date', isLessThan: end)
        .get();
    double total = 0;
    for (var doc in query.docs) {
      total += (doc.data() as Map<String, dynamic>)['milkLiters'] ?? 0.0;
    }
    return total;
  }
}