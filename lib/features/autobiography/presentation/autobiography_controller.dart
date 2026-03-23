import 'package:flutter/foundation.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../data/autobiography_repository.dart';
import '../data/autobiography_repository_impl.dart';
import '../models/autobiography.dart';

class AutobiographyController extends ChangeNotifier {
  AutobiographyController({AutobiographyRepository? repository})
      : _repository = repository ?? AutobiographyRepositoryImpl();

  final AutobiographyRepository _repository;

  bool isLoading = false;
  bool isGenerating = false;
  bool isPublishing = false;
  String? errorMessage;
  Autobiography? autobiography;
  List<Autobiography> autobiographies = const [];

  Future<void> loadAutobiographies() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      autobiographies = await _repository.fetchMyAutobiographies();
      autobiography = autobiographies.isEmpty ? null : autobiographies.first;
    } catch (_) {
      errorMessage = '자서전 목록을 불러오지 못했습니다.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> generate() async {
    isGenerating = true;
    errorMessage = null;
    notifyListeners();

    try {
      autobiography = await _repository.generate();
      autobiographies = [
        autobiography!,
        ...autobiographies.where((item) => item.id != autobiography!.id),
      ];
      return true;
    } catch (error) {
      final message = error.toString();
      if (message.contains('기록을 1개 이상')) {
        errorMessage = '자서전을 생성하려면 먼저 기록을 1개 이상 작성해 주세요.';
      } else if (error is FirebaseFunctionsException) {
        errorMessage = _mapFunctionsError(error);
      } else {
        errorMessage = '자서전 생성에 실패했습니다. Functions 설정을 확인해 주세요.';
      }
      return false;
    } finally {
      isGenerating = false;
      notifyListeners();
    }
  }

  Future<bool> publish(Autobiography autobiography) async {
    isPublishing = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _repository.publish(autobiography);
      autobiographies = autobiographies
          .map(
            (item) => item.id == autobiography.id
                ? Autobiography(
                    id: item.id,
                    userId: item.userId,
                    title: item.title,
                    summary: item.summary,
                    content: item.content,
                    tags: item.tags,
                    createdAt: item.createdAt,
                    updatedAt: item.updatedAt,
                    recordCount: item.recordCount,
                    visibility: 'public',
                  )
                : item,
          )
          .toList();
      this.autobiography = autobiographies.firstWhere(
        (item) => item.id == autobiography.id,
        orElse: () => autobiography,
      );
      return true;
    } catch (_) {
      errorMessage = '피드 공유에 실패했습니다.';
      return false;
    } finally {
      isPublishing = false;
      notifyListeners();
    }
  }

  String _mapFunctionsError(FirebaseFunctionsException error) {
    switch (error.code) {
      case 'not-found':
        return 'Cloud Functions에 generateAutobiography 함수가 배포되지 않았습니다.';
      case 'failed-precondition':
        return error.message ?? 'Functions 사전 설정이 완료되지 않았습니다.';
      case 'unauthenticated':
        return '로그인 상태를 다시 확인해 주세요.';
      case 'permission-denied':
        return 'Functions 호출 권한이 없습니다.';
      case 'unavailable':
        return 'Functions 서버에 연결하지 못했습니다. 네트워크와 배포 상태를 확인해 주세요.';
      case 'internal':
        return error.message ?? 'Functions 내부 오류가 발생했습니다.';
      default:
        return error.message ?? '자서전 생성에 실패했습니다. Functions 설정을 확인해 주세요.';
    }
  }
}
