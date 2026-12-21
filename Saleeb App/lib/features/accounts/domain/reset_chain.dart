import 'package:saleeb_app/features/org/domain/org_tables.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/org/domain/org_models.dart';

/// The password-reset responsibility chain, computed from the **current**
/// organisational assignments (never cached, so it is re-validated whenever a
/// request is shown or processed):
///
/// | account | handlers, in order |
/// |---|---|
/// | Student | assigned Servant → Assistant Secretaries of the group → Family Secretary → Admin |
/// | Servant | Assistant Secretaries of the servant's groups → Family Secretary → Admin |
/// | Assistant Secretary | Family Secretary → Admin |
/// | Secretary | Admin |
/// | Admin | nobody (independent recovery) |
///
/// Belonging to the same family or group gives no authority by itself.
class ResetChain {
  ResetChain({required this.tables, required this.families, required this.person, required this.adminIds});

  final OrgTables tables;
  final List<Map<String, dynamic>> families;
  final PersonLookup person;
  final List<String> Function() adminIds;

  String? _secretaryOf(String? familyId) {
    for (final f in families) {
      if (f['id'] == familyId && f['enabled'] != false) {
        final s = f['secretaryUserId'] as String?;
        final p = s == null ? null : person(s);
        if (p != null && p.active && p.role == UserRole.secretary) return s;
      }
    }
    return null;
  }

  List<String> _active(Iterable<String> ids, UserRole role) => [
    for (final id in ids)
      if (person(id) case final p? when p.active && p.role == role) id,
  ];

  /// Tiers of handlers, nearest first; empty tiers are dropped.
  List<List<String>> tiers(String targetId) {
    final t = person(targetId);
    if (t == null) return const [];
    final admins = _active(adminIds(), UserRole.admin);
    final secretary = _secretaryOf(t.familyId);
    final List<List<String>> raw;
    switch (t.role) {
      case UserRole.student:
        final a = tables.assignmentOf(targetId);
        final servant = a?['servantId'] as String?;
        final group = a?['groupId'] as String?;
        raw = [
          _active([?servant], UserRole.servant),
          group == null ? const [] : _active(tables.assistantsOf(group), UserRole.assistantSecretary),
          [?secretary],
          admins,
        ];
      case UserRole.servant:
        final assistants = <String>{for (final g in tables.groupsOfServant(targetId)) ...tables.assistantsOf(g)};
        raw = [_active(assistants, UserRole.assistantSecretary), [?secretary], admins];
      case UserRole.assistantSecretary:
        raw = [
          [?secretary],
          admins,
        ];
      case UserRole.secretary:
        raw = [admins];
      case UserRole.admin:
        raw = const [];
    }
    return [for (final tier in raw) if (tier.isNotEmpty) tier];
  }

  List<String> handlers(String targetId) => [for (final t in tiers(targetId)) ...t];

  /// May [actorId] process a reset of [targetId] right now?
  bool canHandle(String actorId, String targetId) {
    if (actorId == targetId) return false;
    return handlers(targetId).contains(actorId);
  }

  /// The people notified first (the nearest non-empty tier).
  List<String> directHandlers(String targetId) => tiers(targetId).firstOrNull ?? const [];
}
