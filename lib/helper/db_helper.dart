
import 'package:sixam_mart/local/cache_response.dart';

final database = AppDatabase();

class DbHelper{
  /// [id] is the cache key and must equal [data]'s endPoint (the unique column
  /// the upsert resolves conflicts on).
  static Future<void> insertOrUpdate({required String id, required CacheResponseCompanion data}) async {
    assert(data.endPoint.present && data.endPoint.value == id);
    await database.upsertCacheResponse(data);
  }
}