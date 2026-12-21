import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/home/domain/entities/student_home.dart';
import 'package:saleeb_app/features/home/domain/repositories/home_repository.dart';

/// Student home from `GET api/v1/families/{familyId}/home/me`.
///
/// The server returns the published sections, the counters and the next
/// scheduled session of the student's group. It has no daily-verse,
/// announcement or trip source, so those stay empty here (the screen shows its
/// "no verse today" state) instead of being filled with sample text.
class RemoteHomeRepository implements HomeRepository {
  RemoteHomeRepository(this._dio, {required this._familyId, required this._displayName});

  final Dio _dio;
  final String? Function() _familyId;
  final String Function() _displayName;

  @override
  Future<Result<StudentHomeData>> getStudentHome(String studentId) async {
    final fam = _familyId();
    if (fam == null) return const Result.err(NotFoundFailure('family'));
    try {
      final d = (await _dio.get<Map<String, dynamic>>('families/$fam/home/me')).data!;
      final events = (d['upcomingEvents'] as List? ?? const []);
      final first = events.isEmpty ? null : (events.first as Map).cast<String, dynamic>();
      return Result.ok(StudentHomeData(
        displayName: _displayName(),
        verseReference: '',
        verseText: '',
        nextMeeting: DateTime.tryParse('${d['nextSessionAt'] ?? ''}')?.toLocal(),
        announcementTitle: first?['title'] as String?,
        announcementBody: first?['description'] as String?,
        announcementTitleEn: '${first?['titleEn'] ?? ''}',
        announcementBodyEn: '${first?['descriptionEn'] ?? ''}',
      ));
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }
}
