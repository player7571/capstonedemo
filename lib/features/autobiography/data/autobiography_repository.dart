import '../models/autobiography.dart';

abstract class AutobiographyRepository {
  Future<Autobiography> generate();
  Future<List<Autobiography>> fetchMyAutobiographies();
  Future<void> publish(Autobiography autobiography);
}
