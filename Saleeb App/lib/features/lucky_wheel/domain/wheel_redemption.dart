import 'package:saleeb_app/features/family_content/domain/content_core.dart' show CairoTime;
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart';

/// One prize hand-over (physical / voucher / privilege ...). Owned by the
/// family of the winner; only managers of that family move it forward.
class PrizeRedemption {
  const PrizeRedemption({
    required this.id,
    required this.spinId,
    required this.userId,
    required this.familyId,
    required this.wheelId,
    required this.prizeId,
    required this.prizeNameAr,
    required this.prizeNameEn,
    required this.createdAt,
    this.campaignId,
    this.status = RedemptionStatus.pending,
    this.updatedAt,
    this.updatedBy,
    this.note = '',
    this.expiresAt,
  });

  final String id;
  final String spinId;
  final String userId;
  final String familyId;
  final String wheelId;
  final String? campaignId;
  final String prizeId;
  final String prizeNameAr;
  final String prizeNameEn;
  final DateTime createdAt;
  final RedemptionStatus status;
  final DateTime? updatedAt;
  final String? updatedBy;
  final String note;
  final DateTime? expiresAt;

  PrizeRedemption withStatus(RedemptionStatus s, {String? by, String? note, required DateTime at}) => PrizeRedemption(
    id: id, spinId: spinId, userId: userId, familyId: familyId, wheelId: wheelId, campaignId: campaignId, prizeId: prizeId,
    prizeNameAr: prizeNameAr, prizeNameEn: prizeNameEn, createdAt: createdAt, status: s, updatedAt: at, updatedBy: by ?? updatedBy,
    note: note ?? this.note, expiresAt: expiresAt,
  );

  /// `pending`/`approved` redemptions past their expiry count as expired.
  RedemptionStatus statusAt(DateTime now) =>
      (status == RedemptionStatus.pending || status == RedemptionStatus.approved) && expiresAt != null && !now.toUtc().isBefore(expiresAt!.toUtc()) ? RedemptionStatus.expired : status;

  Map<String, dynamic> toJson() => {
    'id': id, 'spinId': spinId, 'userId': userId, 'familyId': familyId, 'wheelId': wheelId, 'campaignId': campaignId, 'prizeId': prizeId,
    'prizeNameAr': prizeNameAr, 'prizeNameEn': prizeNameEn, 'createdAt': CairoTime.iso(createdAt), 'status': status.name,
    'updatedAt': updatedAt == null ? null : CairoTime.iso(updatedAt!), 'updatedBy': updatedBy, 'note': note,
    'expiresAt': expiresAt == null ? null : CairoTime.iso(expiresAt!),
  };

  factory PrizeRedemption.fromJson(Map<String, dynamic> j) => PrizeRedemption(
    id: '${j['id']}', spinId: '${j['spinId']}', userId: '${j['userId']}', familyId: '${j['familyId']}', wheelId: '${j['wheelId']}',
    campaignId: j['campaignId'] as String?, prizeId: '${j['prizeId']}', prizeNameAr: '${j['prizeNameAr'] ?? ''}', prizeNameEn: '${j['prizeNameEn'] ?? ''}',
    createdAt: CairoTime.parse(j['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    status: RedemptionStatus.values.where((e) => e.name == j['status']).firstOrNull ?? RedemptionStatus.pending,
    updatedAt: CairoTime.parse(j['updatedAt']), updatedBy: j['updatedBy'] as String?, note: '${j['note'] ?? ''}', expiresAt: CairoTime.parse(j['expiresAt']),
  );
}

/// `LuckyWheelAuditLog` entry.
class WheelAuditEntry {
  const WheelAuditEntry({required this.id, required this.at, required this.actorId, required this.familyId, required this.action, this.target = '', this.detail = ''});

  final String id;
  final DateTime at;
  final String actorId;
  final String familyId;
  final String action;
  final String target;
  final String detail;

  Map<String, dynamic> toJson() => {'id': id, 'at': CairoTime.iso(at), 'actorId': actorId, 'familyId': familyId, 'action': action, 'target': target, 'detail': detail};

  factory WheelAuditEntry.fromJson(Map<String, dynamic> j) => WheelAuditEntry(
    id: '${j['id']}', at: CairoTime.parse(j['at']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true), actorId: '${j['actorId']}',
    familyId: '${j['familyId']}', action: '${j['action']}', target: '${j['target'] ?? ''}', detail: '${j['detail'] ?? ''}',
  );
}
