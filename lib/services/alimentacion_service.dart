import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

class AlimentacionService {
  final CollectionReference _collection =
      FirebaseFirestore.instance.collection('feeding_records');

  Stream<List<FeedingRecord>> getFeedingRecords() {
    return _collection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return FeedingRecord.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Stream<List<FeedingRecord>> getFeedingRecordsByAnimal(String animalId) {
    return _collection
        .where('animalId', isEqualTo: animalId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return FeedingRecord.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Future<void> addFeedingRecord(FeedingRecord record) async {
    await _collection.doc(record.id).set(record.toMap());
  }

  Future<void> updateFeedingRecord(FeedingRecord record) async {
    await _collection.doc(record.id).update(record.toMap());
  }

  Future<void> deleteFeedingRecord(String id) async {
    await _collection.doc(id).delete();
  }

  // Costo total de alimentación en un rango de fechas
  Future<double> getTotalFeedingCost(DateTime start, DateTime end) async {
    final query = await _collection
        .where('date', isGreaterThanOrEqualTo: start)
        .where('date', isLessThanOrEqualTo: end)
        .get();
    double total = 0;
    for (var doc in query.docs) {
      total += (doc.data() as Map<String, dynamic>)['cost'] ?? 0.0;
    }
    return total;
  }
}