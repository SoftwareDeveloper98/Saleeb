import 'package:flutter/foundation.dart';

/// Where an image really lives. The reference string stored by features is
/// derived from it (see [MediaAsset.ref]) and never duplicates the image.
enum MediaSourceType {
  /// Shipped inside the app (`assets/...`). Read-only: it can be referenced and
  /// listed but never uploaded over, replaced or deleted at runtime.
  bundled,

  /// Picked on a device and kept by the media storage (`media://<id>`).
  uploaded,

  /// A link to an image hosted elsewhere. Stays external.
  external,
}

enum MediaCategory { products, categories, banners, seasons, characters, events, competitions, achievements, home, general }

enum MediaFit { cover, contain }

@immutable
class MediaAsset {
  const MediaAsset({
    required this.id,
    required this.source,
    required this.ref,
    required this.name,
    this.category = MediaCategory.general,
    this.familyId,
    this.mime,
    this.bytes = 0,
    this.animated = false,
    this.createdBy,
    this.createdAt,
    this.fit = MediaFit.cover,
    this.alignX = 0,
    this.alignY = 0,
  });

  final String id;
  final MediaSourceType source;

  /// What features store: `assets/...`, `media://id` or `https://...`.
  final String ref;
  final String name;
  final MediaCategory category;

  /// `null` = shared across families (bundled art, admin-managed shared media).
  final String? familyId;
  final String? mime;
  final int bytes;
  final bool animated;
  final String? createdBy;
  final DateTime? createdAt;

  /// Display configuration kept next to the asset; the original is untouched.
  final MediaFit fit;
  final double alignX;
  final double alignY;

  bool get isShared => familyId == null;

  MediaAsset copyWith({String? name, MediaCategory? category, MediaFit? fit, double? alignX, double? alignY, String? familyId, bool clearFamily = false}) => MediaAsset(
        id: id,
        source: source,
        ref: ref,
        name: name ?? this.name,
        category: category ?? this.category,
        familyId: clearFamily ? null : (familyId ?? this.familyId),
        mime: mime,
        bytes: bytes,
        animated: animated,
        createdBy: createdBy,
        createdAt: createdAt,
        fit: fit ?? this.fit,
        alignX: alignX ?? this.alignX,
        alignY: alignY ?? this.alignY,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'source': source.name,
        'ref': ref,
        'name': name,
        'category': category.name,
        'familyId': familyId,
        'mime': mime,
        'bytes': bytes,
        'animated': animated,
        'createdBy': createdBy,
        'createdAt': createdAt?.toIso8601String(),
        'fit': fit.name,
        'alignX': alignX,
        'alignY': alignY,
      };

  factory MediaAsset.fromJson(Map<String, dynamic> j) => MediaAsset(
        id: j['id'] as String,
        source: MediaSourceType.values.asNameMap()[j['source']] ?? MediaSourceType.external,
        ref: j['ref'] as String,
        name: j['name'] as String? ?? '',
        category: MediaCategory.values.asNameMap()[j['category']] ?? MediaCategory.general,
        familyId: j['familyId'] as String?,
        mime: j['mime'] as String?,
        bytes: (j['bytes'] as num?)?.toInt() ?? 0,
        animated: j['animated'] as bool? ?? false,
        createdBy: j['createdBy'] as String?,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
        fit: MediaFit.values.asNameMap()[j['fit']] ?? MediaFit.cover,
        alignX: (j['alignX'] as num?)?.toDouble() ?? 0,
        alignY: (j['alignY'] as num?)?.toDouble() ?? 0,
      );
}

/// "This feature uses that image." Used before deleting and for the library's
/// "where is it used" list. It references the asset, never copies it.
@immutable
class MediaUsage {
  const MediaUsage({required this.ref, required this.feature, required this.entityId, this.field = 'image', this.familyId});

  final String ref;
  final String feature;
  final String entityId;
  final String field;
  final String? familyId;

  String get key => '$feature|$entityId|$field|$ref';

  Map<String, dynamic> toJson() => {'ref': ref, 'feature': feature, 'entityId': entityId, 'field': field, 'familyId': familyId};

  factory MediaUsage.fromJson(Map<String, dynamic> j) => MediaUsage(
        ref: j['ref'] as String,
        feature: j['feature'] as String,
        entityId: j['entityId'] as String,
        field: j['field'] as String? ?? 'image',
        familyId: j['familyId'] as String?,
      );
}

@immutable
class MediaAudit {
  const MediaAudit({required this.at, required this.actorId, required this.action, required this.ref, this.familyId, this.detail = ''});

  final DateTime at;
  final String actorId;
  final String action; // upload | add_url | select | replace | delete | rename
  final String ref;
  final String? familyId;
  final String detail;

  Map<String, dynamic> toJson() => {'at': at.toIso8601String(), 'actorId': actorId, 'action': action, 'ref': ref, 'familyId': familyId, 'detail': detail};

  factory MediaAudit.fromJson(Map<String, dynamic> j) => MediaAudit(
        at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
        actorId: j['actorId'] as String? ?? '',
        action: j['action'] as String? ?? '',
        ref: j['ref'] as String? ?? '',
        familyId: j['familyId'] as String?,
        detail: j['detail'] as String? ?? '',
      );
}

/// What a feature field needs from the selector.
@immutable
class MediaFieldSpec {
  const MediaFieldSpec({
    required this.feature,
    this.category = MediaCategory.general,
    this.multiple = false,
    this.maxImages = 8,
    this.aspect,
    this.allowAnimated = false,
    this.maxBytes = MediaLimits.defaultMaxBytes,
    this.familyId,
  });

  final String feature;
  final MediaCategory category;
  final bool multiple;
  final int maxImages;

  /// Suggested width/height (for the preview frame only; images are never distorted).
  final double? aspect;
  final bool allowAnimated;
  final int maxBytes;

  /// The family the content belongs to (selects family-specific media).
  final String? familyId;
}

abstract final class MediaLimits {
  static const defaultMaxBytes = 5 * 1024 * 1024;
  static const maxUrlLength = 2048;
}
