import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/org/domain/org_models.dart';

/// Backend seam of the organisational hierarchy. The mock keeps the relation
/// tables in memory (and on the device); production calls the API, which must
/// re-check every rule and every permission (see the feature README).
abstract interface class OrgRepository {
  /// Notifies when any org data changed (screens reload).
  Listenable get changes;

  /// The families (and their trees) the actor may see.
  Future<Result<List<FamilyNode>>> tree(AppUser actor, {String? familyId});

  /// People that can be put on a position of a family.
  Future<Result<List<OrgCandidate>>> candidates(AppUser actor, {required String familyId, required OrgCandidateKind kind, String? groupId});

  Future<Result<List<OrgAuditEntry>>> audit(AppUser actor, {String? familyId});

  /// The groups and students of the actor (assistant/servant dashboards).
  Future<Result<OrgMine>> mine(AppUser actor);

  /// The student's own path Family → Stage → Group → Servant (null when not placed yet).
  Future<Result<OrgPlacement?>> placement(AppUser actor);

  // ---- structure (secretary)
  Future<Result<String?>> createStage(AppUser actor, String familyId, String name, {String description = ''});
  Future<Result<String?>> updateStage(AppUser actor, String stageId, String name, {String description = ''});
  Future<Result<String?>> setStageStatus(AppUser actor, String stageId, OrgStatus status);
  Future<Result<String?>> createGroup(AppUser actor, String stageId, String name, {String description = ''});
  Future<Result<String?>> updateGroup(AppUser actor, String groupId, String name, {String description = ''});
  Future<Result<String?>> setGroupStatus(AppUser actor, String groupId, OrgStatus status);

  // ---- people
  Future<Result<String?>> assignAssistant(AppUser actor, String groupId, String userId);
  Future<Result<String?>> unassignAssistant(AppUser actor, String groupId, String userId);
  Future<Result<String?>> assignServant(AppUser actor, String groupId, String userId);
  Future<Result<String?>> unassignServant(AppUser actor, String groupId, String userId, {String? moveStudentsTo});
  Future<Result<String?>> moveServant(AppUser actor, String userId, String fromGroupId, String toGroupId, {bool withStudents = true});
  Future<Result<String?>> placeStudent(AppUser actor, String studentId, String groupId, {String? servantId});
  Future<Result<String?>> unplaceStudent(AppUser actor, String studentId);

  /// Sends an announcement to `all`, `family:<id>`, `stage:<id>` or `group:<id>`.
  /// Returns how many people it reaches. Needs the `announce` permission over that audience.
  Future<Result<int>> notify(AppUser actor, {required String audience, required String title, required String body});

  /// Admin: set or clear (`null`) the secretary of a family.
  Future<Result<String?>> changeSecretary(AppUser actor, String familyId, String? userId);
}

enum OrgCandidateKind { secretary, assistant, servant, student }

/// What the signed-in assistant/servant is responsible for.
class OrgMine {
  const OrgMine({required this.groups, required this.students});

  final List<GroupNode> groups;

  /// Students the user can follow up (their own, or their groups').
  final List<OrgPerson> students;
}

/// A student's own place in the hierarchy (names only; ids stay inside).
class OrgPlacement {
  const OrgPlacement({required this.family, required this.stage, required this.group, this.secretary, this.servant, this.assistants = const [], this.familyEn = '', this.stageEn = '', this.groupEn = ''});

  final String family;
  final String stage;
  final String group;
  final String? secretary;
  final String? servant;
  final List<String> assistants;
  final String familyEn;
  final String stageEn;
  final String groupEn;

  String get displayFamily => localizedText(family, familyEn);

  String get displayStage => localizedText(stage, stageEn);

  String get displayGroup => localizedText(group, groupEn);
}
