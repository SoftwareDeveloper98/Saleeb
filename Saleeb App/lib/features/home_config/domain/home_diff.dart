import 'package:saleeb_app/features/home_config/domain/home_config.dart';

/// Which content permissions a layout change needs, derived from the
/// difference between two layouts (never from what the UI claims it did).
///
/// Actions are independent: reordering never implies editing, editing a
/// banner needs `manage_banners` (or `manage_campaigns` for an occasion
/// banner), changing a time window needs `schedule`, and the offers section
/// needs `manage_offers`.
abstract final class HomeDiff {
  static Set<String> neededActions(HomeConfig before, HomeConfig after) {
    final b = {for (final s in before.sections) s.id: s};
    final a = {for (final s in after.sections) s.id: s};
    final need = <String>{};
    if (a.keys.any((id) => !b.containsKey(id))) need.add('add');
    if (b.keys.any((id) => !a.containsKey(id))) need.add('delete');
    final common = [for (final s in before.sections) if (a.containsKey(s.id)) s.id];
    final order = [for (final s in after.sections) if (b.containsKey(s.id)) s.id];
    if (common.join('|') != order.join('|')) need.add('reorder');
    for (final id in common) {
      final x = b[id]!;
      final y = a[id]!;
      if (x.enabled != y.enabled) need.add('toggle');
      if (_schedule(x) != _schedule(y)) need.add('schedule');
      if (_body(x) == _body(y)) continue;
      switch (y.type) {
        case HomeSectionType.offers:
          need.add('manage_offers');
        case HomeSectionType.banner:
          need.add(_campaignTouched(x, y) ? 'manage_campaigns' : 'manage_banners');
        default:
          need.add('edit');
      }
    }
    return need;
  }

  /// Section ids whose change is only banner work (used by `publish_banners`).
  static bool onlyBanners(HomeConfig before, HomeConfig after) {
    final b = {for (final s in before.sections) s.id: s};
    if (before.sections.length != after.sections.length) return false;
    var changed = false;
    for (final s in after.sections) {
      final x = b[s.id];
      if (x == null) return false;
      if (x.toJson().toString() == s.toJson().toString()) continue;
      if (s.type != HomeSectionType.banner) return false;
      changed = true;
    }
    final order = [for (final s in after.sections) s.id].join('|');
    return changed && order == [for (final s in before.sections) s.id].join('|');
  }

  static bool _campaignTouched(HomeSection x, HomeSection y) {
    final bi = {for (final i in x.items) i.id: i};
    final ai = {for (final i in y.items) i.id: i};
    for (final id in {...bi.keys, ...ai.keys}) {
      final p = bi[id];
      final q = ai[id];
      if (p?.toJson().toString() == q?.toJson().toString()) continue;
      if (p?.occasion != null || q?.occasion != null) return true;
    }
    return false;
  }

  /// Everything about a section except its on/off switch and time windows.
  static String _body(HomeSection s) {
    final j = Map<String, Object?>.from(s.toJson())
      ..remove('enabled')
      ..remove('startsAt')
      ..remove('endsAt');
    j['items'] = [
      for (final i in s.items)
        (Map<String, Object?>.from(i.toJson())
          ..remove('startsAt')
          ..remove('endsAt')),
    ];
    return j.toString();
  }

  static String _schedule(HomeSection s) => '${s.startsAt}|${s.endsAt}|${[for (final i in s.items) '${i.id}:${i.startsAt}:${i.endsAt}'].join(',')}';
}
