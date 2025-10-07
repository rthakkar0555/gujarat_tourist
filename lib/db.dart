import 'dart:math';
import 'package:mongo_dart/mongo_dart.dart' as m;

class AppDatabase {
  static final AppDatabase instance = AppDatabase._internal();
  m.Db? _db;
  AppDatabase._internal();

  Future<m.Db> get database async {
    if (_db != null && _db!.isConnected) return _db!;
    final uri = 'mongodb+srv://rishi:rishi123@cluster0.1tfj3.mongodb.net/gujarat?retryWrites=true&w=majority';
    final db = await m.Db.create(uri);
    await db.open();
    _db = db;
    await _ensureIndexesAndSeed();
    return db;
  }

  Future<void> _ensureIndexesAndSeed() async {
    final db = await database;
    final users = db.collection('users');
    final places = db.collection('places');
    await users.createIndex(keys: {'email': 1}, unique: true);
    final count = await places.count();
    if (count == 0) {
      await places.insertMany([
        {'title': 'Statue of Unity', 'city': 'Kevadia', 'desc': 'Tallest statue dedicated to Sardar Patel'},
        {'title': 'Somnath Temple', 'city': 'Somnath', 'desc': 'Historic Jyotirlinga temple on Arabian Sea'},
        {'title': 'Gir National Park', 'city': 'Sasan Gir', 'desc': 'Asiatic lion sanctuary and wildlife'},
        {'title': 'Rann of Kutch', 'city': 'Kutch', 'desc': 'White salt desert and culture'},
        {'title': 'Sabarmati Ashram', 'city': 'Ahmedabad', 'desc': 'Gandhi ashram and museum'},
      ]);
    }
  }

  Future<int> registerUser(String name, String email, String password) async {
    final db = await database;
    final users = db.collection('users');
    final res = await users.insertOne({'name': name, 'email': email, 'password': password});
    return res.id != null ? 1 : 0;
  }

  Future<Map<String, Object?>?> login(String email, String password) async {
    final db = await database;
    final users = db.collection('users');
    final doc = await users.findOne({'email': email, 'password': password});
    if (doc == null) return null;
    return {'email': doc['email'] as String, 'name': doc['name'] as String? ?? ''};
  }

  Future<List<Map<String, Object?>>> getPlaces() async {
    final db = await database;
    final places = db.collection('places');
    final list = await places.find(m.where.sortBy('title')).toList();
    return list.map((e) => {
      'id': (e['_id'] as m.ObjectId).toHexString(),
      'title': e['title'] as String? ?? '',
      'city': e['city'] as String? ?? '',
      'desc': e['desc'] as String? ?? '',
    }).toList();
  }

  String _randTicket() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(8, (_) => chars[r.nextInt(chars.length)]).join();
  }

  Future<int> createTicket({required String userEmail, required String placeId, required String visitDate}) async {
    final db = await database;
    final tickets = db.collection('tickets');
    final res = await tickets.insertOne({
      'userEmail': userEmail,
      'placeId': m.ObjectId.parse(placeId),
      'ticketNo': _randTicket(),
      'visitDate': visitDate,
    });
    return res.id != null ? 1 : 0;
  }

  Future<List<Map<String, Object?>>> getUserTickets(String userEmail) async {
    final db = await database;
    final tickets = db.collection('tickets');
    final places = db.collection('places');
    final list = await tickets.find(m.where.eq('userEmail', userEmail).sortBy('_id', descending: true)).toList();
    final out = <Map<String, Object?>>[];
    for (final t in list) {
      final pid = t['placeId'] as m.ObjectId?;
      final p = pid == null ? null : await places.findOne({'_id': pid});
      out.add({
        'ticketNo': t['ticketNo'] as String? ?? '',
        'visitDate': t['visitDate'] as String? ?? '',
        'title': p?['title'] as String? ?? '',
        'city': p?['city'] as String? ?? '',
      });
    }
    return out;
  }
}


