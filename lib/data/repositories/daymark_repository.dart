import '../database/local_database.dart';

/// The only door to stored data. Screens never touch the database directly.
class DaymarkRepository {
  DaymarkRepository(this._db);

  final LocalDatabase _db;

  Future<DaymarkData> load() => _db.read();

  Future<void> save(DaymarkData data) => _db.write(data);
}
