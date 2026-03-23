import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/firestore_paths.dart';
import '../../features/auth/models/user_profile.dart';
import '../../features/autobiography/models/autobiography.dart';
import '../../features/feed/models/feed_comment.dart';
import '../../features/feed/models/feed_post.dart';
import '../../features/recommendation/models/reading_log.dart';
import '../../features/record/models/life_record.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<void> createUserDocument(UserProfile userProfile) {
    final now = FieldValue.serverTimestamp();

    return _firestore.collection(FirestorePaths.users).doc(userProfile.id).set({
      'uid': userProfile.id,
      'name': userProfile.name,
      'email': userProfile.email,
      'isAnonymous': userProfile.isAnonymous,
      'createdAt': now,
      'updatedAt': now,
    });
  }

  Future<void> saveRecord({
    required String userId,
    required String title,
    required String content,
  }) async {
    final document = _firestore.collection(FirestorePaths.records).doc();
    final now = FieldValue.serverTimestamp();

    await document.set({
      'id': document.id,
      'userId': userId,
      'title': title.trim(),
      'content': content.trim(),
      'createdAt': now,
      'updatedAt': now,
    });
  }

  Future<List<LifeRecord>> fetchRecords({
    required String userId,
  }) async {
    final snapshot = await _firestore
        .collection(FirestorePaths.records)
        .where('userId', isEqualTo: userId)
        .get();

    final records = snapshot.docs.map((doc) {
      final data = doc.data();
      return LifeRecord(
        id: data['id'] as String? ?? doc.id,
        userId: data['userId'] as String? ?? '',
        title: data['title'] as String? ?? '',
        content: data['content'] as String? ?? '',
        createdAt: _parseTimestamp(data['createdAt']),
        updatedAt: _parseTimestampOrNull(data['updatedAt']),
      );
    }).toList();

    records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return records;
  }

  Future<Autobiography> saveAutobiography({
    required String userId,
    required String title,
    required String summary,
    required String content,
    required List<String> tags,
    required int recordCount,
  }) async {
    final document = _firestore.collection(FirestorePaths.autobiographies).doc();
    final now = FieldValue.serverTimestamp();

    await document.set({
      'id': document.id,
      'userId': userId,
      'title': title.trim(),
      'summary': summary.trim(),
      'content': content.trim(),
      'tags': tags,
      'recordCount': recordCount,
      'visibility': 'private',
      'createdAt': now,
      'updatedAt': now,
    });

    final saved = await document.get();
    final data = saved.data();
    if (data == null) {
      throw StateError('자서전 저장 결과를 불러오지 못했습니다.');
    }

    return Autobiography(
      id: data['id'] as String? ?? document.id,
      userId: data['userId'] as String? ?? userId,
      title: data['title'] as String? ?? title,
      summary: data['summary'] as String? ?? summary,
      content: data['content'] as String? ?? content,
      tags: _toStringList(data['tags']),
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestampOrNull(data['updatedAt']),
      recordCount: data['recordCount'] as int? ?? recordCount,
      visibility: data['visibility'] as String? ?? 'private',
    );
  }

  Future<List<Autobiography>> fetchAutobiographies({
    required String userId,
  }) async {
    final snapshot = await _firestore
        .collection(FirestorePaths.autobiographies)
        .where('userId', isEqualTo: userId)
        .get();

    final autobiographies = snapshot.docs.map((doc) {
      final data = doc.data();
      return Autobiography(
        id: data['id'] as String? ?? doc.id,
        userId: data['userId'] as String? ?? '',
        title: data['title'] as String? ?? '',
        summary: data['summary'] as String? ?? '',
        content: data['content'] as String? ?? '',
        tags: _toStringList(data['tags']),
        createdAt: _parseTimestamp(data['createdAt']),
        updatedAt: _parseTimestampOrNull(data['updatedAt']),
        recordCount: data['recordCount'] as int? ?? 0,
        visibility: data['visibility'] as String? ?? 'private',
      );
    }).toList();

    autobiographies.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return autobiographies;
  }

  Future<void> publishAutobiography({
    required UserProfile currentUser,
    required Autobiography autobiography,
  }) async {
    final now = FieldValue.serverTimestamp();
    final preview = _buildPreview(autobiography.content);

    await _firestore.collection(FirestorePaths.feedPosts).doc(autobiography.id).set({
      'id': autobiography.id,
      'autobiographyId': autobiography.id,
      'authorId': currentUser.id,
      'authorName': currentUser.name,
      'authorEmail': currentUser.email,
      'title': autobiography.title,
      'preview': autobiography.summary.trim().isEmpty ? preview : autobiography.summary,
      'summary': autobiography.summary,
      'content': autobiography.content,
      'tags': autobiography.tags,
      'recordCount': autobiography.recordCount,
      'commentCount': 0,
      'visibility': 'public',
      'createdAt': now,
    });

    await _firestore
        .collection(FirestorePaths.autobiographies)
        .doc(autobiography.id)
        .update({
      'visibility': 'public',
      'updatedAt': now,
    });
  }

  Future<List<FeedPost>> fetchFeedPosts() async {
    final snapshot = await _firestore
        .collection(FirestorePaths.feedPosts)
        .where('visibility', isEqualTo: 'public')
        .get();

    final posts = snapshot.docs.map((doc) {
      final data = doc.data();
      return FeedPost(
        id: data['id'] as String? ?? doc.id,
        autobiographyId: data['autobiographyId'] as String? ?? '',
        authorId: data['authorId'] as String? ?? '',
        authorName: data['authorName'] as String? ?? '사용자',
        title: data['title'] as String? ?? '',
        preview: data['preview'] as String? ?? '',
        summary: data['summary'] as String? ?? '',
        content: data['content'] as String? ?? '',
        tags: _toStringList(data['tags']),
        recordCount: data['recordCount'] as int? ?? 0,
        commentCount: data['commentCount'] as int? ?? 0,
        visibility: data['visibility'] as String? ?? 'private',
        createdAt: _parseTimestamp(data['createdAt']),
      );
    }).toList();

    posts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return posts;
  }

  Future<List<FeedComment>> fetchFeedComments({
    required String postId,
  }) async {
    final snapshot = await _firestore
        .collection(FirestorePaths.feedPosts)
        .doc(postId)
        .collection(FirestorePaths.comments)
        .get();

    final comments = snapshot.docs.map((doc) {
      final data = doc.data();
      return FeedComment(
        id: data['id'] as String? ?? doc.id,
        postId: data['postId'] as String? ?? postId,
        authorId: data['authorId'] as String? ?? '',
        authorName: data['authorName'] as String? ?? '사용자',
        content: data['content'] as String? ?? '',
        createdAt: _parseTimestamp(data['createdAt']),
      );
    }).toList();

    comments.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return comments;
  }

  Future<void> addFeedComment({
    required String postId,
    required UserProfile currentUser,
    required String content,
  }) async {
    final postRef = _firestore.collection(FirestorePaths.feedPosts).doc(postId);
    final commentRef = postRef.collection(FirestorePaths.comments).doc();

    await _firestore.runTransaction((transaction) async {
      final postSnapshot = await transaction.get(postRef);
      final postData = postSnapshot.data();
      if (!postSnapshot.exists || postData == null) {
        throw StateError('피드 글을 찾을 수 없습니다.');
      }
      if (postData['visibility'] != 'public') {
        throw StateError('공개 글에만 댓글을 작성할 수 있습니다.');
      }

      final currentCount = postData['commentCount'] as int? ?? 0;
      final now = FieldValue.serverTimestamp();

      transaction.set(commentRef, {
        'id': commentRef.id,
        'postId': postId,
        'authorId': currentUser.id,
        'authorName': currentUser.name,
        'content': content.trim(),
        'createdAt': now,
      });
      transaction.update(postRef, {
        'commentCount': currentCount + 1,
      });
    });
  }

  Future<void> deleteFeedComment({
    required String postId,
    required String commentId,
    required String currentUserId,
  }) async {
    final postRef = _firestore.collection(FirestorePaths.feedPosts).doc(postId);
    final commentRef =
        postRef.collection(FirestorePaths.comments).doc(commentId);

    await _firestore.runTransaction((transaction) async {
      final postSnapshot = await transaction.get(postRef);
      final commentSnapshot = await transaction.get(commentRef);

      final postData = postSnapshot.data();
      final commentData = commentSnapshot.data();
      if (!postSnapshot.exists || postData == null) {
        throw StateError('피드 글을 찾을 수 없습니다.');
      }
      if (!commentSnapshot.exists || commentData == null) {
        throw StateError('댓글을 찾을 수 없습니다.');
      }
      if (commentData['authorId'] != currentUserId) {
        throw StateError('본인 댓글만 삭제할 수 있습니다.');
      }

      final currentCount = postData['commentCount'] as int? ?? 0;
      transaction.delete(commentRef);
      transaction.update(postRef, {
        'commentCount': currentCount > 0 ? currentCount - 1 : 0,
      });
    });
  }

  Future<List<ReadingLog>> fetchReadingLogs({
    required String userId,
  }) async {
    final snapshot = await _firestore
        .collection(FirestorePaths.readingLogs)
        .where('userId', isEqualTo: userId)
        .get();

    final logs = snapshot.docs.map((doc) {
      final data = doc.data();
      return ReadingLog(
        id: data['id'] as String? ?? doc.id,
        userId: data['userId'] as String? ?? userId,
        postId: data['postId'] as String? ?? '',
        tags: _toStringList(data['tags']),
        readSeconds: data['readSeconds'] as int? ?? 0,
        createdAt: _parseTimestamp(data['createdAt']),
      );
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return logs;
  }

  Future<void> saveReadingLog({
    required UserProfile currentUser,
    required FeedPost post,
    required int readSeconds,
  }) async {
    final document = _firestore.collection(FirestorePaths.readingLogs).doc();
    final now = FieldValue.serverTimestamp();

    await document.set({
      'id': document.id,
      'userId': currentUser.id,
      'postId': post.id,
      'autobiographyId': post.autobiographyId,
      'tags': post.tags,
      'readSeconds': readSeconds,
      'createdAt': now,
    });
  }

  String _buildPreview(String content) {
    final normalized = content.replaceAll('\n', ' ').trim();
    if (normalized.length <= 120) {
      return normalized;
    }
    return '${normalized.substring(0, 120)}...';
  }

  DateTime _parseTimestamp(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  DateTime? _parseTimestampOrNull(Object? value) {
    if (value == null) {
      return null;
    }
    return _parseTimestamp(value);
  }

  List<String> _toStringList(Object? value) {
    if (value is List) {
      return value.whereType<String>().toList();
    }
    return const [];
  }
}
