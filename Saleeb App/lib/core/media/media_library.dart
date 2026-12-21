import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/media/bundled_media.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_validation.dart';
import 'package:saleeb_app/core/permissions/access_engine.dart';
import 'package:saleeb_app/core/permissions/permission_catalog.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Where uploaded bytes live. The mock keeps them in local storage; a real
/// backend replaces this with an upload to object storage and returns a URL.
abstract interface class MediaStorage {
  Future<void> put(String id, Uint8List bytes);
  Uint8List? get(String id);
  Future<void> remove(String id);
}

class LocalMediaStorage implements MediaStorage {
  LocalMediaStorage(this._storage);

  final LocalStorage _storage;
  final Map<String, Uint8List> _mem = {};

  static String _k(String id) => 'media_blob_$id';

  @override
  Future<void> put(String id, Uint8List bytes) async {
    _mem[id] = bytes;
    await _storage.writeJson(_k(id), base64Encode(bytes));
  }

  @override
  Uint8List? get(String id) {
    final hit = _mem[id];
    if (hit != null) return hit;
    final raw = _storage.readJson(_k(id));
    if (raw is! String) return null;
    return _mem[id] = base64Decode(raw);
  }

  @override
  Future<void> remove(String id) async {
    _mem.remove(id);
    await _storage.remove(_k(id));
  }
}

/// The one media service every feature uses. It owns assets, their usages and
/// the audit trail, and enforces `media.*` rights and family isolation.
///
/// MOCK: records live in local storage. The same methods map to REST calls
/// (`POST /media`, `POST /media/url`, `GET /media`, `DELETE /media/:id` ...)
/// where the server decides who may see or change what.
class MediaLibrary extends ChangeNotifier {
  MediaLibrary(this._storage, this._engine, this._blobs, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final LocalStorage _storage;
  final AccessEngine _engine;
  final MediaStorage _blobs;
  final DateTime Function() _now;

  static const _kAssets = 'media_assets';
  static const _kUsages = 'media_usages';
  static const _kAudit = 'media_audit';
  static const maxAudit = 300;

  List<MediaAsset>? _assets;
  List<MediaUsage>? _usages;
  List<MediaAudit>? _audit;

  List<MediaAsset> get _a => _assets ??= _loadList(_kAssets, MediaAsset.fromJson);
  List<MediaUsage> get _u => _usages ??= _loadList(_kUsages, MediaUsage.fromJson);
  List<MediaAudit> get _l => _audit ??= _loadList(_kAudit, MediaAudit.fromJson);

  List<T> _loadList<T>(String key, T Function(Map<String, dynamic>) f) {
    final raw = _storage.readJson(key);
    if (raw is! List) return <T>[];
    return [
      for (final e in raw)
        if (e is Map) f(Map<String, dynamic>.from(e)),
    ];
  }

  Future<void> _save() async {
    await _storage.writeJson(_kAssets, [for (final a in _a) a.toJson()]);
    await _storage.writeJson(_kUsages, [for (final u in _u) u.toJson()]);
    await _storage.writeJson(_kAudit, [for (final e in _l) e.toJson()]);
    notifyListeners();
  }

  // ------------------------------------------------------------- rights

  bool _can(AppUser actor, String action, {String? familyId}) {
    final key = PermissionCatalog.keyOf('media', action);
    if (actor.role == UserRole.admin) return true;
    return _engine.can(actor, key, scope: familyId == null ? null : AccessScope.family(familyId));
  }

  /// May [actor] use the selector for [action] (`upload`, `add_external_url`, `select_existing`)?
  bool canUse(AppUser actor, String action, {String? familyId}) => _can(actor, action, familyId: familyId);

  /// The family [actor] works in when none is given. `null` for an admin
  /// without a selected family.
  String? defaultFamily(AppUser actor) => actor.familyId;

  /// Families whose media [actor] may see.
  Set<String> _families(AppUser actor) => actor.role == UserRole.admin ? const {} : _engine.familiesOf(actor);

  bool _visible(AppUser actor, MediaAsset a) {
    if (a.isShared) return true;
    if (actor.role == UserRole.admin) return true;
    return _families(actor).contains(a.familyId);
  }

  /// Shared assets need `manage_shared_assets` to be changed; family assets
  /// need the action inside their family.
  bool _canChange(AppUser actor, MediaAsset a, String action) {
    if (a.source == MediaSourceType.bundled) return false;
    if (a.isShared) return actor.role == UserRole.admin || _can(actor, 'manage_shared_assets');
    return _can(actor, action, familyId: a.familyId) && _visible(actor, a);
  }

  // ------------------------------------------------------------- browse

  /// Everything [actor] may pick from: bundled art, shared media and the media
  /// of their own families. Never another family's private media.
  List<MediaAsset> browse(AppUser actor, {MediaCategory? category, String query = '', MediaSourceType? source, String? familyId, bool animatedOnly = false, bool allowAnimated = true}) {
    if (!(_can(actor, 'view') || _can(actor, 'select_existing'))) return const [];
    final q = query.trim().toLowerCase();
    final out = <MediaAsset>[
      ...BundledMedia.all,
      ..._a.where((a) => _visible(actor, a) && (familyId == null || a.isShared || a.familyId == familyId)),
    ];
    return [
      for (final a in out)
        if ((category == null || a.category == category) && (source == null || a.source == source) && (q.isEmpty || a.name.toLowerCase().contains(q)) && (allowAnimated || !a.animated) && (!animatedOnly || a.animated)) a,
    ];
  }

  MediaAsset? byRef(String ref) {
    final b = BundledMedia.byRef(ref);
    if (b != null) return b;
    for (final a in _a) {
      if (a.ref == ref) return a;
    }
    return null;
  }

  MediaAsset? byId(String id) {
    for (final a in [...BundledMedia.all, ..._a]) {
      if (a.id == id) return a;
    }
    return null;
  }

  Uint8List? bytesOf(String ref) => ref.startsWith('media://') ? _blobs.get(ref.substring(8)) : null;

  // ------------------------------------------------------------- add

  String _family(AppUser actor, MediaFieldSpec spec) => spec.familyId ?? actor.familyId ?? '';

  /// Uploads [bytes]. The same bytes in the same scope return the existing
  /// asset (no duplicate file).
  Future<Result<MediaAsset>> upload(AppUser actor, Uint8List bytes, {required String fileName, required MediaFieldSpec spec, String? name, bool shared = false}) async {
    // An admin who is not working inside a family adds shared media.
    final asShared = shared || (actor.role == UserRole.admin && _family(actor, spec).isEmpty);
    final fam = asShared ? null : _family(actor, spec);
    if (!asShared && fam!.isEmpty) return const Result.err(ValidationFailure('media.err.noFamily'));
    if (asShared ? !(actor.role == UserRole.admin || _can(actor, 'manage_shared_assets')) : !_can(actor, 'upload', familyId: fam)) return const Result.err(UnauthorizedFailure());
    final check = MediaValidation.file(bytes, fileName: fileName, spec: spec);
    if (!check.ok) return Result.err(ValidationFailure(check.messageKey));
    final hash = _hash(bytes);
    for (final a in _a) {
      if (a.source == MediaSourceType.uploaded && a.id.endsWith(':$hash') && a.familyId == fam) return Result.ok(a);
    }
    final id = 'up:${_now().microsecondsSinceEpoch.toRadixString(36)}:$hash';
    try {
      await _blobs.put(id, bytes);
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
    final asset = MediaAsset(
      id: id,
      source: MediaSourceType.uploaded,
      ref: 'media://$id',
      name: (name ?? fileName).trim().isEmpty ? 'image' : (name ?? fileName).trim(),
      category: spec.category,
      familyId: fam,
      mime: check.mime,
      bytes: bytes.length,
      animated: check.animated,
      createdBy: actor.id,
      createdAt: _now(),
    );
    _a.add(asset);
    _log(actor, 'upload', asset.ref, fam);
    await _save();
    return Result.ok(asset);
  }

  /// Registers an external link as a reusable reference (not downloaded).
  Future<Result<MediaAsset>> addUrl(AppUser actor, String url, {required MediaFieldSpec spec, String? name}) async {
    final fam = _family(actor, spec);
    if (fam.isEmpty && actor.role != UserRole.admin) return const Result.err(ValidationFailure('media.err.noFamily'));
    if (!_can(actor, 'add_external_url', familyId: fam.isEmpty ? null : fam)) return const Result.err(UnauthorizedFailure());
    final check = MediaValidation.url(url);
    if (!check.ok) return Result.err(ValidationFailure(check.messageKey));
    final u = url.trim();
    for (final a in _a) {
      if (a.source == MediaSourceType.external && a.ref == u && a.familyId == (fam.isEmpty ? null : fam)) return Result.ok(a);
    }
    final id = 'url:${_now().microsecondsSinceEpoch.toRadixString(36)}';
    final host = Uri.parse(u).host;
    final asset = MediaAsset(id: id, source: MediaSourceType.external, ref: u, name: (name ?? host).trim(), category: spec.category, familyId: fam.isEmpty ? null : fam, mime: check.mime, animated: check.animated, createdBy: actor.id, createdAt: _now());
    _a.add(asset);
    _log(actor, 'add_url', u, asset.familyId);
    await _save();
    return Result.ok(asset);
  }

  /// Confirms that [actor] may use an existing asset in a field.
  Result<MediaAsset> select(AppUser actor, String assetId, {MediaFieldSpec? spec}) {
    final a = byId(assetId);
    if (a == null) return const Result.err(NotFoundFailure());
    if (!_visible(actor, a)) return const Result.err(UnauthorizedFailure());
    if (!_can(actor, 'select_existing', familyId: a.isShared ? null : a.familyId)) return const Result.err(UnauthorizedFailure());
    if (spec != null && a.animated && !spec.allowAnimated) return const Result.err(ValidationFailure('media.err.animatedNotAllowed'));
    return Result.ok(a);
  }

  // ------------------------------------------------------------- manage

  Future<Result<MediaAsset>> update(AppUser actor, String assetId, {String? name, MediaCategory? category, MediaFit? fit, double? alignX, double? alignY}) async {
    final a = byId(assetId);
    if (a == null) return const Result.err(NotFoundFailure());
    if (!_visible(actor, a) || !_canChange(actor, a, 'manage_library')) return const Result.err(UnauthorizedFailure());
    final n = a.copyWith(name: name, category: category, fit: fit, alignX: alignX, alignY: alignY);
    _a[_a.indexWhere((e) => e.id == assetId)] = n;
    _log(actor, 'rename', a.ref, a.familyId, detail: name ?? '');
    await _save();
    return Result.ok(n);
  }

  /// Display settings for an image the actor may use (cover/contain, position).
  /// The original is never touched.
  Future<Result<MediaAsset>> setDisplay(AppUser actor, String assetId, {MediaFit? fit, double? alignX, double? alignY}) async {
    final a = byId(assetId);
    if (a == null) return const Result.err(NotFoundFailure());
    if (a.source == MediaSourceType.bundled) return Result.ok(a);
    if (!_visible(actor, a) || !_canChange(actor, a, 'replace')) return const Result.err(UnauthorizedFailure());
    final n = a.copyWith(fit: fit, alignX: alignX, alignY: alignY);
    _a[_a.indexWhere((e) => e.id == assetId)] = n;
    await _save();
    return Result.ok(n);
  }

  /// Replaces an uploaded file in place. The id and reference stay the same,
  /// so every feature using it shows the new image and nothing breaks.
  Future<Result<MediaAsset>> replace(AppUser actor, String assetId, Uint8List bytes, {required String fileName, required MediaFieldSpec spec}) async {
    final a = byId(assetId);
    if (a == null) return const Result.err(NotFoundFailure());
    if (a.source != MediaSourceType.uploaded) return const Result.err(ValidationFailure('media.err.notReplaceable'));
    if (!_canChange(actor, a, 'replace')) return const Result.err(UnauthorizedFailure());
    final check = MediaValidation.file(bytes, fileName: fileName, spec: spec);
    if (!check.ok) return Result.err(ValidationFailure(check.messageKey)); // the old file is untouched
    try {
      await _blobs.put(a.id, bytes);
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
    final n = MediaAsset(id: a.id, source: a.source, ref: a.ref, name: a.name, category: a.category, familyId: a.familyId, mime: check.mime, bytes: bytes.length, animated: check.animated, createdBy: a.createdBy, createdAt: a.createdAt, fit: a.fit, alignX: a.alignX, alignY: a.alignY);
    _a[_a.indexWhere((e) => e.id == assetId)] = n;
    _log(actor, 'replace', a.ref, a.familyId);
    await _save();
    return Result.ok(n);
  }

  /// Deletes an asset only when nothing uses it. Bundled art cannot be deleted.
  Future<Result<void>> delete(AppUser actor, String assetId) async {
    final a = byId(assetId);
    if (a == null) return const Result.err(NotFoundFailure());
    if (a.source == MediaSourceType.bundled) return const Result.err(ValidationFailure('media.err.bundledReadonly'));
    if (!_canChange(actor, a, 'delete')) return const Result.err(UnauthorizedFailure());
    if (usagesOf(a.ref).isNotEmpty) return const Result.err(ValidationFailure('media.err.inUse'));
    _a.removeWhere((e) => e.id == assetId);
    if (a.source == MediaSourceType.uploaded) await _blobs.remove(a.id);
    _log(actor, 'delete', a.ref, a.familyId);
    await _save();
    return const Result.ok(null);
  }

  // ------------------------------------------------------------- usages

  List<MediaUsage> usagesOf(String ref) => [for (final u in _u) if (u.ref == ref) u];

  /// Where an asset is used, limited to what [actor] may see.
  List<MediaUsage> usagesFor(AppUser actor, String ref) => [
        for (final u in usagesOf(ref))
          if (actor.role == UserRole.admin || u.familyId == null || _families(actor).contains(u.familyId)) u,
      ];

  /// A feature calls this when it saves an entity: the field now uses exactly
  /// [refs]. Removing an image from a product only drops this usage; the asset
  /// (possibly shared) stays.
  Future<void> syncUsages({required String feature, required String entityId, String field = 'image', required Iterable<String> refs, String? familyId}) async {
    final next = {for (final r in refs) if (r.isNotEmpty) r};
    _u.removeWhere((u) => u.feature == feature && u.entityId == entityId && u.field == field && !next.contains(u.ref));
    for (final r in next) {
      if (!_u.any((u) => u.feature == feature && u.entityId == entityId && u.field == field && u.ref == r)) {
        _u.add(MediaUsage(ref: r, feature: feature, entityId: entityId, field: field, familyId: familyId));
      }
    }
    await _save();
  }

  /// Rebuilds all usages of one field of one feature inside [familyId] from
  /// the features' current data ([refsByEntity]). One write, safe to repeat.
  Future<void> replaceUsages({required String feature, String field = 'image', String? familyId, required Map<String, Iterable<String>> refsByEntity}) async {
    _u.removeWhere((u) => u.feature == feature && u.field == field && u.familyId == familyId);
    for (final e in refsByEntity.entries) {
      for (final r in {for (final r in e.value) if (r.isNotEmpty) r}) {
        _u.add(MediaUsage(ref: r, feature: feature, entityId: e.key, field: field, familyId: familyId));
      }
    }
    await _save();
  }

  Future<void> clearUsages({required String feature, required String entityId}) async {
    _u.removeWhere((u) => u.feature == feature && u.entityId == entityId);
    await _save();
  }

  List<MediaAudit> auditFor(AppUser actor) => [
        for (final e in _l.reversed)
          if (actor.role == UserRole.admin || e.familyId == null || _families(actor).contains(e.familyId)) e,
      ];

  void _log(AppUser actor, String action, String ref, String? familyId, {String detail = ''}) {
    _l.add(MediaAudit(at: _now(), actorId: actor.id, action: action, ref: ref, familyId: familyId, detail: detail));
    if (_l.length > maxAudit) _l.removeRange(0, _l.length - maxAudit);
  }

  /// Records that [actor] chose an existing asset (for the audit trail).
  Future<void> noteSelected(AppUser actor, MediaAsset a) async {
    _log(actor, 'select', a.ref, a.familyId);
    await _save();
  }

  /// Two small rolling hashes + length (web-safe integer ranges). Only for
  /// "same file already uploaded"; not a security measure.
  static String _hash(Uint8List b) {
    var h1 = 7;
    var h2 = 131;
    for (final x in b) {
      h1 = (h1 * 31 + x) & 0x3FFFFFFF;
      h2 = (h2 * 37 + x + 1) & 0x3FFFFFFF;
    }
    return '${b.length.toRadixString(36)}${h1.toRadixString(36)}${h2.toRadixString(36)}';
  }
}
