import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

class SanidadService {
  final CollectionReference _collection =
      FirebaseFirestore.instance.collection('health_events');

  Stream<List<HealthEvent>> getHealthEvents() {
    return _collection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return HealthEvent.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Stream<List<HealthEvent>> getHealthEventsByAnimal(String animalId) {
    return _collection
        .where('animalId', isEqualTo: animalId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return HealthEvent.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Future<void> addHealthEvent(HealthEvent event) async {
    await _collection.doc(event.id).set(event.toMap());
  }

  Future<void> updateHealthEvent(HealthEvent event) async {
    await _collection.doc(event.id).update(event.toMap());
  }

  Future<void> deleteHealthEvent(String id) async {
    await _collection.doc(id).delete();
  }

  // Próximas vacunas (nextDueDate <= today + 7 días)
  Future<List<HealthEvent>> getUpcomingVaccines() async {
    final now = DateTime.now();
    final nextWeek = now.add(const Duration(days: 7));
    final query = await _collection
        .where('eventType', isEqualTo: 'vaccine')
        .where('nextDueDate', isGreaterThanOrEqualTo: now)
        .where('nextDueDate', isLessThanOrEqualTo: nextWeek)
        .get();
    return query.docs.map((doc) {
      return HealthEvent.fromMap(doc.id, doc.data() as Map<String, dynamic>);
    }).toList();
  }
}