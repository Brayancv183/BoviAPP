import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models.dart';

class AnimalService {
  final CollectionReference _col =
      FirebaseFirestore.instance.collection('animals');
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Stream<List<Animal>> getAnimals() {
    return _col.orderBy('createdAt', descending: true).snapshots().map((s) =>
        s.docs.map((d) => Animal.fromMap(d.id, d.data() as Map<String, dynamic>)).toList());
  }

  Stream<List<Animal>> getActiveAnimals() {
    return _col.where('status', isEqualTo: 'activo').snapshots().map((s) =>
        s.docs.map((d) => Animal.fromMap(d.id, d.data() as Map<String, dynamic>)).toList());
  }

  Future<Animal?> getAnimal(String id) async {
    final doc = await _col.doc(id).get();
    if (doc.exists) return Animal.fromMap(id, doc.data() as Map<String, dynamic>);
    return null;
  }

  Future<String?> uploadPhoto(String animalId, File imageFile) async {
    try {
      final ext = imageFile.path.split('.').last;
      final ref = _storage.ref().child('animals/$animalId/photo.$ext');
      final task = await ref.putFile(imageFile);
      return await task.ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  Future<void> addAnimal(Animal animal, {File? photoFile}) async {
    String? photoUrl = animal.photoUrl;
    if (photoFile != null) photoUrl = await uploadPhoto(animal.id, photoFile);
    await _col.doc(animal.id).set(_withPhoto(animal, photoUrl).toMap());
  }

  Future<void> updateAnimal(Animal animal, {File? photoFile}) async {
    String? photoUrl = animal.photoUrl;
    if (photoFile != null) photoUrl = await uploadPhoto(animal.id, photoFile);
    await _col.doc(animal.id).update(_withPhoto(animal, photoUrl).toMap());
  }

  Animal _withPhoto(Animal a, String? photoUrl) => Animal(
    id: a.id, tagNumber: a.tagNumber, name: a.name, type: a.type,
    breed: a.breed, sex: a.sex, birthDate: a.birthDate, status: a.status,
    weight: a.weight, potrero: a.potrero, motherId: a.motherId,
    fatherId: a.fatherId, photoUrl: photoUrl, notes: a.notes,
    createdAt: a.createdAt, createdBy: a.createdBy,
  );

  Future<void> deleteAnimal(String id) async {
    await _col.doc(id).delete();
    try {
      final list = await _storage.ref().child('animals/$id').listAll();
      for (final item in list.items) { await item.delete(); }
    } catch (_) {}
  }

  Future<Map<String, int>> getStatusCounts() async {
    final snap = await _col.get();
    final counts = {'activo': 0, 'vendido': 0, 'muerto': 0, 'macho': 0, 'hembra': 0};
    for (var doc in snap.docs) {
      final data = doc.data() as Map<String, dynamic>;
      counts[data['status'] ?? 'activo'] = (counts[data['status'] ?? 'activo'] ?? 0) + 1;
      counts[data['sex'] ?? 'hembra'] = (counts[data['sex'] ?? 'hembra'] ?? 0) + 1;
    }
    return counts;
  }
}
