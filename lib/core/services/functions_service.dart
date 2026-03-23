import 'package:cloud_functions/cloud_functions.dart';

import '../../features/record/models/life_record.dart';
import '../constants/firebase_constants.dart';

class FunctionsService {
  FunctionsService({FirebaseFunctions? functions})
      : _functions = functions ?? FirebaseFunctions.instance;

  final FirebaseFunctions _functions;

  Future<Map<String, dynamic>> generateAutobiography({
    required String userId,
    required String userName,
    required List<LifeRecord> records,
  }) async {
    final callable = _functions.httpsCallable(
      FirebaseConstants.generateAutobiographyFunction,
    );

    final response = await callable.call<Map<String, dynamic>>({
      'userId': userId,
      'userName': userName,
      'records': records
          .map(
            (record) => {
              'id': record.id,
              'title': record.title,
              'content': record.content,
              'createdAt': record.createdAt.toIso8601String(),
            },
          )
          .toList(),
    });

    final data = response.data;
    if (data['title'] == null ||
        data['summary'] == null ||
        data['content'] == null ||
        data['tags'] == null) {
      throw StateError('자서전 생성 결과가 비어 있습니다.');
    }

    return Map<String, dynamic>.from(data);
  }
}
