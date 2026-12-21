import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/agpeya/domain/agpeya_domain.dart';

/// Hour names and times come from `assets/content/agpeya/agpeya_hours.json`.
/// Prayer text is read from `assets/content/agpeya/<hourId>.json`
/// (`{hour, source, sections:[{title, titleEn?, lang?, paragraphs, paragraphsEn?, service?}]}`). No prayer text is
/// bundled: the owner of the text (or a licence holder) has to supply it.
class AssetAgpeyaRepository implements AgpeyaRepository {
  AssetAgpeyaRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  static const contentDir = 'assets/content/agpeya';

  // Everything is read once and kept: switching between hours/prayers must not re-read or re-parse JSON.
  Set<String>? _have;
  Result<List<AgpeyaHour>>? _hours;
  final _prayers = <String, Result<AgpeyaPrayer>>{};
  Result<AgpeyaSchedule>? _schedule;

  Future<Set<String>> _available() async {
    return _have ??= await _readAvailable();
  }

  Future<Set<String>> _readAvailable() async {
    try {
      final m = await AssetManifest.loadFromAssetBundle(_bundle);
      return {
        for (final a in m.listAssets())
          if (a.startsWith('$contentDir/') && a.endsWith('.json'))
            a.substring(contentDir.length + 1, a.length - 5),
      };
    } on Object {
      return <String>{};
    }
  }

  @override
  Future<Result<List<AgpeyaHour>>> hours() async {
    final cached = _hours;
    if (cached != null) return cached;
    final r = await _readHours();
    if (r.valueOrNull != null) _hours = r;
    return r;
  }

  Future<Result<List<AgpeyaHour>>> _readHours() async {
    try {
      final have = await _available();
      final raw = jsonDecode(
        await _bundle.loadString('assets/content/agpeya/agpeya_hours.json'),
      ) as List<dynamic>;
      final list = [
        for (final h in raw.cast<Map<String, dynamic>>())
          AgpeyaHour(
            id: h['id'] as String,
            order: h['order'] as int,
            nameAr: h['nameAr'] as String,
            nameEn: h['nameEn'] as String,
            time: h['time'] as String,
            titleAr: (h['titleAr'] as String?) ?? '',
            titleEn: (h['titleEn'] as String?) ?? '',
            subtitleAr: (h['subtitleAr'] as String?) ?? '',
            subtitleEn: (h['subtitleEn'] as String?) ?? '',
            services: (h['services'] as int?) ?? 1,
            hasText: have.contains(h['id']),
          ),
      ]..sort((a, b) => a.order.compareTo(b.order));
      return Result.ok(list);
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<AgpeyaPrayer>> prayer(String hourId) async {
    final cached = _prayers[hourId];
    if (cached != null) return cached;
    final r = await _readPrayer(hourId);
    if (r.valueOrNull != null) _prayers[hourId] = r;
    return r;
  }

  Future<Result<AgpeyaPrayer>> _readPrayer(String hourId) async {
    final all = await hours();
    final hour = all.valueOrNull?.where((h) => h.id == hourId).firstOrNull;
    if (hour == null) {
      return Result.err(all.failureOrNull ?? const NotFoundFailure('hour'));
    }
    if (!hour.hasText) return const Result.err(ContentMissingFailure('agpeya'));
    try {
      final d = jsonDecode(
        await _bundle.loadString('$contentDir/$hourId.json'),
      ) as Map<String, dynamic>;
      return Result.ok(
        AgpeyaPrayer(
          hour: hour,
          source: (d['source'] as String?) ?? '',
          sections: [
            for (final s
                in (d['sections'] as List<dynamic>)
                    .cast<Map<String, dynamic>>())
              AgpeyaSection(
                title: s['title'] as String,
                paragraphs: (s['paragraphs'] as List<dynamic>).cast<String>(),
                service: s['service'] as int?,
                titleEn: (s['titleEn'] as String?) ?? '',
                lang: (s['lang'] as String?) ?? 'ar',
                paragraphsEn:
                    ((s['paragraphsEn'] as List<dynamic>?) ?? const [])
                        .cast<String>(),
              ),
          ],
        ),
      );
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<AgpeyaSchedule>> schedule() async {
    return _schedule ??= await _readSchedule();
  }

  Future<Result<AgpeyaSchedule>> _readSchedule() async {
    try {
      final d = jsonDecode(
        await _bundle.loadString('assets/content/agpeya/agpeya_schedule.json'),
      ) as Map<String, dynamic>;
      return Result.ok(AgpeyaSchedule.fromJson(d));
    } on Object {
      return Result.ok(
        AgpeyaSchedule.standard(),
      ); // a missing/invalid file never blocks the feature
    }
  }
}
