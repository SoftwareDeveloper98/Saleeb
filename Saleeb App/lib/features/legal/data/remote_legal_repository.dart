import 'package:dio/dio.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/legal/domain/entities/legal_document.dart';
import 'package:saleeb_app/features/legal/domain/repositories/legal_repository.dart';

/// Legal catalogue and consent endpoints (`api/v1/legal/*`).
class RemoteLegalRepository implements LegalRepository {
  RemoteLegalRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<List<LegalDocument>>> documents() async {
    try {
      final res = await _dio.get<List<dynamic>>('legal/documents');
      final docs = <LegalDocument>[];
      for (final raw in res.data ?? const []) {
        if (raw is! Map) continue;
        final key = '${raw['key'] ?? ''}';
        if (key.isEmpty) continue;
        docs.add(LegalDocument(
          key: key,
          titleEn: '${raw['titleEn'] ?? key}',
          titleAr: '${raw['titleAr'] ?? raw['titleEn'] ?? key}',
          path: '${raw['path'] ?? '/$key'}',
          version: '${raw['version'] ?? LegalDocument.currentVersion}',
        ));
      }
      return Result.ok(docs);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<void>> acceptConsent({
    required String version,
    String? guardianName,
    String? guardianPhone,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        'legal/consents',
        data: {
          'version': version.trim(),
          if (guardianName?.trim().isNotEmpty == true) 'guardianName': guardianName!.trim(),
          if (guardianPhone?.trim().isNotEmpty == true) 'guardianPhone': guardianPhone!.trim(),
        },
      );
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }
}
