import 'package:cloud_firestore/cloud_firestore.dart';

DateTime _parseDate(dynamic v) {
  if (v == null) return DateTime.now();
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  if (v is String) { try { return DateTime.parse(v); } catch (_) {} }
  return DateTime.now();
}

// ─── UserRole ────────────────────────────────────────────────
enum UserRole { admin, mayordomo, trabajador }

class AppUser {
  final String id, name, email;
  final UserRole role;
  bool active;
  final DateTime createdAt;
  AppUser({required this.id, required this.name, required this.email, required this.role, this.active = true, required this.createdAt});
  String get roleLabel => role == UserRole.admin ? 'Administrador' : role == UserRole.mayordomo ? 'Mayordomo' : 'Trabajador';
  bool get canEdit => role == UserRole.admin || role == UserRole.mayordomo;
  bool get isAdmin => role == UserRole.admin;
  Map<String,dynamic> toMap() => {'id':id,'name':name,'email':email,'role':role.name,'active':active,'createdAt':createdAt};
  factory AppUser.fromMap(String id, Map<String,dynamic> d) => AppUser(
    id:id, name:d['name']??'', email:d['email']??'',
    role: UserRole.values.firstWhere((e)=>e.name==(d['role']??'trabajador'), orElse:()=>UserRole.trabajador),
    active: d['active'] is bool ? d['active'] : true,
    createdAt: _parseDate(d['createdAt']),
  );
}

// ─── Animal ──────────────────────────────────────────────────
enum AnimalType { bovino, porcino, equino }
enum AnimalStatus { activo, vendido, muerto, secado }
enum AnimalCategory { vacaProduccion, vacaGestante, novilla, ternero, toro, macho }

class Animal {
  final String id, tagNumber, name, breed, sex, createdBy;
  final AnimalType type;
  final AnimalStatus status;
  final AnimalCategory category;
  final DateTime birthDate, createdAt;
  final double weight;
  final String? potrero, motherId, fatherId, photoUrl, notes;

  Animal({required this.id, required this.tagNumber, required this.name, required this.type,
    required this.breed, required this.sex, required this.birthDate, required this.status,
    this.category = AnimalCategory.vacaProduccion, this.weight = 0, this.potrero,
    this.motherId, this.fatherId, this.photoUrl, this.notes,
    required this.createdAt, required this.createdBy});

  int get ageMonths { final n=DateTime.now(); return (n.year-birthDate.year)*12+n.month-birthDate.month; }
  String get ageLabel { final m=ageMonths; if(m<12)return '$m m'; final y=m~/12,r=m%12; return r>0?'${y}a ${r}m':'$y años'; }
  String get statusLabel => switch(status){ AnimalStatus.activo=>'Activo', AnimalStatus.vendido=>'Vendido', AnimalStatus.muerto=>'Muerto', AnimalStatus.secado=>'Secado' };
  String get typeLabel => switch(type){ AnimalType.bovino=>'Bovino', AnimalType.porcino=>'Porcino', AnimalType.equino=>'Equino' };
  String get categoryLabel => switch(category){ AnimalCategory.vacaProduccion=>'Vaca producción', AnimalCategory.vacaGestante=>'Vaca gestante', AnimalCategory.novilla=>'Novilla', AnimalCategory.ternero=>'Ternero', AnimalCategory.toro=>'Toro', AnimalCategory.macho=>'Macho ceba' };

  Map<String,dynamic> toMap() => {
    'tagNumber':tagNumber,'name':name,'type':type.name,'breed':breed,'sex':sex,
    'birthDate':birthDate,'status':status.name,'category':category.name,
    'weight':weight,'potrero':potrero,'motherId':motherId,'fatherId':fatherId,
    'photoUrl':photoUrl,'notes':notes,'createdAt':createdAt,'createdBy':createdBy,
  };
  factory Animal.fromMap(String id, Map<String,dynamic> d) => Animal(
    id:id, tagNumber:d['tagNumber']??'', name:d['name']??'',
    type: AnimalType.values.firstWhere((e)=>e.name==(d['type']??'bovino'), orElse:()=>AnimalType.bovino),
    breed:d['breed']??'', sex:d['sex']??'hembra',
    birthDate:_parseDate(d['birthDate']),
    status: AnimalStatus.values.firstWhere((e)=>e.name==(d['status']??'activo'), orElse:()=>AnimalStatus.activo),
    category: AnimalCategory.values.firstWhere((e)=>e.name==(d['category']??'vacaProduccion'), orElse:()=>AnimalCategory.vacaProduccion),
    weight:(d['weight']??0).toDouble(), potrero:d['potrero'], motherId:d['motherId'],
    fatherId:d['fatherId'], photoUrl:d['photoUrl'], notes:d['notes'],
    createdAt:_parseDate(d['createdAt']), createdBy:d['createdBy']??'',
  );
}

// ─── MilkRecord ──────────────────────────────────────────────
class MilkRecord {
  final String id, animalId;
  final DateTime date;
  final double milkLitersAM, milkLitersPM;
  final String? notes;
  final double pricePerLiter;

  MilkRecord({required this.id, required this.animalId, required this.date,
    this.milkLitersAM=0, this.milkLitersPM=0, this.notes, this.pricePerLiter=0});
  double get totalLiters => milkLitersAM + milkLitersPM;
  double get revenue => totalLiters * pricePerLiter;

  Map<String,dynamic> toMap() => {'animalId':animalId,'date':date,'milkLitersAM':milkLitersAM,'milkLitersPM':milkLitersPM,'milkLiters':totalLiters,'notes':notes,'pricePerLiter':pricePerLiter};
  factory MilkRecord.fromMap(String id, Map<String,dynamic> d) => MilkRecord(
    id:id, animalId:d['animalId']??'', date:_parseDate(d['date']),
    milkLitersAM:(d['milkLitersAM']??d['milkLiters']??0).toDouble(),
    milkLitersPM:(d['milkLitersPM']??0).toDouble(),
    notes:d['notes'], pricePerLiter:(d['pricePerLiter']??0).toDouble(),
  );
}

// ─── HealthEvent ─────────────────────────────────────────────
enum HealthEventType { vaccine, disease, treatment }

class HealthEvent {
  final String id, animalId, description, productName, dose, vetName;
  final HealthEventType eventType;
  final DateTime date;
  final DateTime? nextDueDate;
  final double cost;
  final List<String> attachments;

  HealthEvent({required this.id, required this.animalId, required this.eventType, required this.date,
    required this.description, required this.productName, required this.dose,
    this.nextDueDate, required this.cost, required this.vetName, this.attachments=const[]});

  String get typeLabel => switch(eventType){ HealthEventType.vaccine=>'Vacuna', HealthEventType.disease=>'Enfermedad', HealthEventType.treatment=>'Tratamiento' };
  bool get isUpcoming => nextDueDate != null && nextDueDate!.isAfter(DateTime.now());
  int get daysUntilNext => nextDueDate != null ? nextDueDate!.difference(DateTime.now()).inDays : 999;

  Map<String,dynamic> toMap() => {'animalId':animalId,'eventType':eventType.name,'date':date,'description':description,'productName':productName,'dose':dose,'nextDueDate':nextDueDate,'cost':cost,'vetName':vetName,'attachments':attachments};
  factory HealthEvent.fromMap(String id, Map<String,dynamic> d) => HealthEvent(
    id:id, animalId:d['animalId']??'',
    eventType:HealthEventType.values.firstWhere((e)=>e.name==(d['eventType']??'vaccine')),
    date:_parseDate(d['date']), description:d['description']??'',
    productName:d['productName']??'', dose:d['dose']??'',
    nextDueDate:d['nextDueDate']!=null?_parseDate(d['nextDueDate']):null,
    cost:(d['cost']??0).toDouble(), vetName:d['vetName']??'',
    attachments:List<String>.from(d['attachments']??[]),
  );
}

// ─── FeedingRecord ───────────────────────────────────────────
class FeedingRecord {
  final String id, feedType;
  final String? animalId, groupId, notes;
  final double quantityKg, costPerKg;
  final DateTime date;

  FeedingRecord({required this.id, this.animalId, this.groupId, required this.feedType,
    required this.quantityKg, required this.costPerKg, required this.date, this.notes});
  double get totalCost => quantityKg * costPerKg;

  Map<String,dynamic> toMap() => {'animalId':animalId,'groupId':groupId,'feedType':feedType,'quantityKg':quantityKg,'costPerKg':costPerKg,'cost':totalCost,'date':date,'notes':notes};
  factory FeedingRecord.fromMap(String id, Map<String,dynamic> d) => FeedingRecord(
    id:id, animalId:d['animalId'], groupId:d['groupId'], feedType:d['feedType']??'',
    quantityKg:(d['quantityKg']??0).toDouble(),
    costPerKg:(d['costPerKg']??(d['cost']!=null&&d['quantityKg']!=null&&d['quantityKg']!=0?(d['cost']/d['quantityKg']):0)??0).toDouble(),
    date:_parseDate(d['date']), notes:d['notes'],
  );
}

// ─── Insumo (Inventario) ─────────────────────────────────────
enum InsumoCategory { medicamento, alimento, herramienta, otro }

class Insumo {
  final String id, name, unit;
  final InsumoCategory category;
  final double quantity, minStock, costPerUnit;
  final DateTime? expiryDate;
  final String? notes;

  Insumo({required this.id, required this.name, required this.unit, required this.category,
    required this.quantity, required this.minStock, required this.costPerUnit,
    this.expiryDate, this.notes});

  bool get isLowStock => quantity <= minStock;
  bool get isExpiringSoon => expiryDate != null && expiryDate!.difference(DateTime.now()).inDays <= 30;
  String get categoryLabel => switch(category){ InsumoCategory.medicamento=>'Medicamento', InsumoCategory.alimento=>'Alimento', InsumoCategory.herramienta=>'Herramienta', InsumoCategory.otro=>'Otro' };

  Map<String,dynamic> toMap() => {'name':name,'unit':unit,'category':category.name,'quantity':quantity,'minStock':minStock,'costPerUnit':costPerUnit,'expiryDate':expiryDate,'notes':notes};
  factory Insumo.fromMap(String id, Map<String,dynamic> d) => Insumo(
    id:id, name:d['name']??'', unit:d['unit']??'kg',
    category:InsumoCategory.values.firstWhere((e)=>e.name==(d['category']??'otro'), orElse:()=>InsumoCategory.otro),
    quantity:(d['quantity']??0).toDouble(), minStock:(d['minStock']??0).toDouble(),
    costPerUnit:(d['costPerUnit']??0).toDouble(),
    expiryDate:d['expiryDate']!=null?_parseDate(d['expiryDate']):null,
    notes:d['notes'],
  );
}

// ─── Potrero ─────────────────────────────────────────────────
enum PotreroStatus { disponible, ocupado, descanso, mantenimiento }

class Potrero {
  final String id, name;
  final PotreroStatus status;
  final double areaHa, capacidadUA;
  final DateTime? lastRotation, nextRotation;
  final String? currentCrop, notes;
  final int animalesActuales;

  Potrero({required this.id, required this.name, required this.status, required this.areaHa,
    required this.capacidadUA, this.lastRotation, this.nextRotation, this.currentCrop,
    this.notes, this.animalesActuales=0});

  double get ocupacionPct => capacidadUA > 0 ? (animalesActuales / capacidadUA).clamp(0,1) : 0;
  String get statusLabel => switch(status){ PotreroStatus.disponible=>'Disponible', PotreroStatus.ocupado=>'Ocupado', PotreroStatus.descanso=>'En descanso', PotreroStatus.mantenimiento=>'Mantenimiento' };

  Map<String,dynamic> toMap() => {'name':name,'status':status.name,'areaHa':areaHa,'capacidadUA':capacidadUA,'lastRotation':lastRotation,'nextRotation':nextRotation,'currentCrop':currentCrop,'notes':notes,'animalesActuales':animalesActuales};
  factory Potrero.fromMap(String id, Map<String,dynamic> d) => Potrero(
    id:id, name:d['name']??'',
    status:PotreroStatus.values.firstWhere((e)=>e.name==(d['status']??'disponible'), orElse:()=>PotreroStatus.disponible),
    areaHa:(d['areaHa']??0).toDouble(), capacidadUA:(d['capacidadUA']??0).toDouble(),
    lastRotation:d['lastRotation']!=null?_parseDate(d['lastRotation']):null,
    nextRotation:d['nextRotation']!=null?_parseDate(d['nextRotation']):null,
    currentCrop:d['currentCrop'], notes:d['notes'],
    animalesActuales:(d['animalesActuales']??0).toInt(),
  );
}

// ─── Reproduccion ────────────────────────────────────────────
enum ReproduccionType { celo, inseminacion, confirmacionPrenez, parto, destete }

class ReproduccionEvent {
  final String id, animalId;
  final ReproduccionType type;
  final DateTime date;
  final String? toroId, observaciones, padreRaza;
  final bool prenezConfirmada;
  final DateTime? fechaParto;
  final double pesoNacimiento;

  ReproduccionEvent({required this.id, required this.animalId, required this.type, required this.date,
    this.toroId, this.observaciones, this.padreRaza, this.prenezConfirmada=false,
    this.fechaParto, this.pesoNacimiento=0});

  String get typeLabel => switch(type){ ReproduccionType.celo=>'Celo detectado', ReproduccionType.inseminacion=>'Inseminación', ReproduccionType.confirmacionPrenez=>'Confirmación preñez', ReproduccionType.parto=>'Parto', ReproduccionType.destete=>'Destete' };
  int get diasGestacion => fechaParto != null ? fechaParto!.difference(date).inDays : 0;

  Map<String,dynamic> toMap() => {'animalId':animalId,'type':type.name,'date':date,'toroId':toroId,'observaciones':observaciones,'padreRaza':padreRaza,'prenezConfirmada':prenezConfirmada,'fechaParto':fechaParto,'pesoNacimiento':pesoNacimiento};
  factory ReproduccionEvent.fromMap(String id, Map<String,dynamic> d) => ReproduccionEvent(
    id:id, animalId:d['animalId']??'',
    type:ReproduccionType.values.firstWhere((e)=>e.name==(d['type']??'celo'), orElse:()=>ReproduccionType.celo),
    date:_parseDate(d['date']), toroId:d['toroId'], observaciones:d['observaciones'],
    padreRaza:d['padreRaza'], prenezConfirmada:d['prenezConfirmada']??false,
    fechaParto:d['fechaParto']!=null?_parseDate(d['fechaParto']):null,
    pesoNacimiento:(d['pesoNacimiento']??0).toDouble(),
  );
}

// ─── FinanceRecord ───────────────────────────────────────────
enum TransactionType { income, expense }
enum FinanceCategory { leche, ventaAnimal, alimento, veterinario, manoObra, insumos, otros }

class FinanceRecord {
  final String id, description;
  final TransactionType type;
  final FinanceCategory category;
  final double amount;
  final DateTime date;
  final String? animalId, attachmentUrl;

  FinanceRecord({required this.id, required this.type, required this.category,
    required this.amount, required this.date, required this.description,
    this.animalId, this.attachmentUrl});

  String get categoryLabel => switch(category){ FinanceCategory.leche=>'Leche', FinanceCategory.ventaAnimal=>'Venta animal', FinanceCategory.alimento=>'Alimento', FinanceCategory.veterinario=>'Veterinario', FinanceCategory.manoObra=>'Mano de obra', FinanceCategory.insumos=>'Insumos', FinanceCategory.otros=>'Otros' };

  Map<String,dynamic> toMap() => {'type':type.name,'category':category.name,'amount':amount,'date':date,'description':description,'animalId':animalId,'attachmentUrl':attachmentUrl};
  factory FinanceRecord.fromMap(String id, Map<String,dynamic> d) => FinanceRecord(
    id:id, type:TransactionType.values.firstWhere((e)=>e.name==(d['type']??'expense')),
    category:FinanceCategory.values.firstWhere((e)=>e.name==(d['category']??'otros')),
    amount:(d['amount']??0).toDouble(), date:_parseDate(d['date']),
    description:d['description']??'', animalId:d['animalId'], attachmentUrl:d['attachmentUrl'],
  );
}
