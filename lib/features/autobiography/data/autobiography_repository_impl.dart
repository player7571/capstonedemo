import '../../../core/services/firebase_auth_service.dart';
import '../../../core/services/firestore_service.dart';
import '../../../core/services/functions_service.dart';
import '../../record/data/record_repository_impl.dart';
import '../models/autobiography.dart';
import 'autobiography_repository.dart';

class AutobiographyRepositoryImpl implements AutobiographyRepository {
  AutobiographyRepositoryImpl({
    FirebaseAuthService? authService,
    FirestoreService? firestoreService,
    FunctionsService? functionsService,
    RecordRepositoryImpl? recordRepository,
  })  : _authService = authService ?? FirebaseAuthService(),
        _firestoreService = firestoreService ?? FirestoreService(),
        _functionsService = functionsService ?? FunctionsService(),
        _recordRepository = recordRepository ?? RecordRepositoryImpl();

  final FirebaseAuthService _authService;
  final FirestoreService _firestoreService;
  final FunctionsService _functionsService;
  final RecordRepositoryImpl _recordRepository;

  @override
  Future<List<Autobiography>> fetchMyAutobiographies() async {
    final currentUser = await _authService.currentUser();
    final userId = currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw StateError('로그인된 사용자가 없습니다.');
    }

    return _firestoreService.fetchAutobiographies(userId: userId);
  }

  @override
  Future<Autobiography> generate() async {
    final currentUser = await _authService.currentUser();
    if (currentUser == null) {
      throw StateError('로그인된 사용자가 없습니다.');
    }

    final records = await _recordRepository.fetchMyRecords();
    if (records.isEmpty) {
      throw StateError('자서전을 생성하려면 먼저 기록을 1개 이상 작성해 주세요.');
    }

    final result = await _functionsService.generateAutobiography(
      userId: currentUser.id,
      userName: currentUser.name,
      records: records,
    );

    final title = result['title'] as String? ?? '${currentUser.name}님의 삶의 이야기';
    final summary = result['summary'] as String? ?? '';
    final content = result['content'] as String? ?? '';
    final tags = (result['tags'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList();
    if (content.trim().isEmpty) {
      throw StateError('생성된 자서전 내용이 비어 있습니다.');
    }

    return _firestoreService.saveAutobiography(
      userId: currentUser.id,
      title: title,
      summary: summary,
      content: content,
      tags: tags,
      recordCount: records.length,
    );
  }

  @override
  Future<void> publish(Autobiography autobiography) async {
    final currentUser = await _authService.currentUser();
    if (currentUser == null) {
      throw StateError('로그인된 사용자가 없습니다.');
    }

    if (autobiography.userId != currentUser.id) {
      throw StateError('다른 사용자의 자서전은 공유할 수 없습니다.');
    }

    await _firestoreService.publishAutobiography(
      currentUser: currentUser,
      autobiography: autobiography,
    );
  }
}
