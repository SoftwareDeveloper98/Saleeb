import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/media/media_library.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_validation.dart';
import 'package:saleeb_app/features/org/domain/org_tables.dart';
import 'package:saleeb_app/core/permissions/access_engine.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/permission_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:shared_preferences/shared_preferences.dart';

AppUser u(String id, UserRole role, String? fam) => AppUser(id: id, role: role, fullName: id, displayName: id, familyId: fam, churchId: 'CH-001');

Uint8List png([int extra = 0]) => Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, ...List.filled(20 + extra, 1)]);
Uint8List jpg() => Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, ...List.filled(20, 2)]);
Uint8List gif() => Uint8List.fromList([0x47, 0x49, 0x46, 0x38, 0x39, 0x61, ...List.filled(20, 3)]);
Uint8List webp() => Uint8List.fromList([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50, ...List.filled(10, 4)]);

void main() {
  final admin = u('ADM', UserRole.admin, null);
  final sec1 = u('SEC1', UserRole.secretary, 'F1');
  final sec2 = u('SEC2', UserRole.secretary, 'F2');
  final asst1 = u('AST1', UserRole.assistantSecretary, 'F1');
  final srv1 = u('SRV1', UserRole.servant, 'F1');
  final stu = u('S1', UserRole.student, 'F1');
  final people = [admin, sec1, sec2, asst1, srv1, stu];

  late MediaLibrary lib;
  late AuthorizationService authz;
  late DateTime now;
  const spec1 = MediaFieldSpec(feature: 'shop.product', category: MediaCategory.products, familyId: 'F1');

  Future<void> fresh() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorage(prefs);
    now = DateTime.utc(2026, 12, 13, 12);
    authz = AuthorizationService()..load(PermissionGrants.empty);
    final dir = MemoryDirectory(users: people, org: OrgTables(), families: ['F1', 'F2']);
    final engine = AccessEngine(authz, dir);
    lib = MediaLibrary(storage, engine, LocalMediaStorage(storage), now: () => now);
  }

  group('validation (bytes, not extensions)', () {
    const spec = MediaFieldSpec(feature: 'x');
    test('real image types are recognised', () {
      expect(MediaValidation.sniff(png()), 'image/png');
      expect(MediaValidation.sniff(jpg()), 'image/jpeg');
      expect(MediaValidation.sniff(webp()), 'image/webp');
      expect(MediaValidation.sniff(gif()), 'image/gif');
    });
    test('svg / html / text / exe are rejected even when named .png', () {
      final svg = Uint8List.fromList('<svg xmlns="http://www.w3.org/2000/svg"></svg>'.codeUnits);
      expect(MediaValidation.file(svg, fileName: 'a.png', spec: spec).problem, MediaProblem.unsupportedType);
      expect(MediaValidation.file(Uint8List.fromList('MZ....'.codeUnits), fileName: 'a.jpg', spec: spec).ok, false);
    });
    test('a renamed file is caught (png bytes called .jpg)', () {
      expect(MediaValidation.file(png(), fileName: 'photo.jpg', spec: spec).problem, MediaProblem.mismatch);
    });
    test('size limit and empty file', () {
      expect(MediaValidation.file(png(), fileName: 'a.png', spec: const MediaFieldSpec(feature: 'x', maxBytes: 10)).problem, MediaProblem.tooLarge);
      expect(MediaValidation.file(Uint8List(0), spec: spec).problem, MediaProblem.empty);
    });
    test('animated images only where the field allows them', () {
      expect(MediaValidation.file(gif(), fileName: 'a.gif', spec: spec).problem, MediaProblem.animatedNotAllowed);
      expect(MediaValidation.file(gif(), fileName: 'a.gif', spec: const MediaFieldSpec(feature: 'x', allowAnimated: true)).ok, true);
    });
    test('urls: only http(s), no credentials, no junk text', () {
      expect(MediaValidation.url('https://example.com/a.jpg').ok, true);
      expect(MediaValidation.url('http://cdn.example.com/x?id=3').ok, true);
      expect(MediaValidation.url('hello world').problem, MediaProblem.badUrl);
      expect(MediaValidation.url('javascript:alert(1)').ok, false);
      expect(MediaValidation.url('file:///etc/passwd').problem, MediaProblem.notHttp);
      expect(MediaValidation.url('https://user:pw@example.com/a.png').problem, MediaProblem.urlCredentials);
      expect(MediaValidation.url('').problem, MediaProblem.empty);
      expect(MediaValidation.url('https://nodot/a.png').problem, MediaProblem.badUrl);
    });
    test('bundled paths cannot escape assets/', () {
      expect(MediaValidation.bundledPath('assets/images/saleeb/hero_home.jpg'), true);
      expect(MediaValidation.bundledPath('assets/../secret'), false);
      expect(MediaValidation.bundledPath('/data/user/0/file.png'), false);
    });
  });

  group('permissions', () {
    test('catalog still valid with the media module', () {
      expect(PermissionCatalog.validate(), isEmpty);
      expect(PermissionCatalog.byKey('media.upload'), isNotNull);
      expect(PermissionCatalog.byKey('media.manage_shared_assets')!.delegatable, false);
    });
    test('defaults: servant reuses only; assistant uploads; student nothing', () async {
      await fresh();
      expect(lib.canUse(srv1, 'select_existing', familyId: 'F1'), true);
      expect(lib.canUse(srv1, 'upload', familyId: 'F1'), false);
      expect(lib.canUse(asst1, 'upload', familyId: 'F1'), true);
      expect(lib.canUse(asst1, 'delete', familyId: 'F1'), false);
      expect(lib.canUse(sec1, 'delete', familyId: 'F1'), true);
      expect(lib.canUse(sec1, 'manage_shared_assets'), false);
      expect(lib.canUse(stu, 'view'), false);
      expect(lib.browse(stu), isEmpty);
    });
    test('an explicit grant lets a servant upload ("where explicitly authorised")', () async {
      await fresh();
      authz.load(authz.grants.withUser('SRV1', 'media', const ModuleGrant(actions: {'upload': GrantEffect.allow})));
      expect(lib.canUse(srv1, 'upload', familyId: 'F1'), true);
    });
    test('a servant without the right cannot upload', () async {
      await fresh();
      final r = await lib.upload(srv1, png(), fileName: 'a.png', spec: spec1);
      expect(r.isErr, true);
    });
  });

  group('upload / url / select', () {
    test('admin uploads a product image; it persists and is readable as bytes', () async {
      await fresh();
      final r = await lib.upload(admin, png(), fileName: 'p.png', spec: spec1);
      expect(r.isOk, true);
      final a = r.valueOrNull!;
      expect(a.source, MediaSourceType.uploaded);
      expect(a.ref.startsWith('media://'), true);
      expect(a.familyId, 'F1');
      expect(lib.bytesOf(a.ref)!.length, png().length);
    });
    test('assets survive a restart (new library over the same storage)', () async {
      await fresh();
      final a = (await lib.upload(sec1, png(), fileName: 'p.png', spec: spec1)).valueOrNull!;
      final prefs = await SharedPreferences.getInstance();
      final st = LocalStorage(prefs);
      final again = MediaLibrary(st, AccessEngine(authz, MemoryDirectory(users: people, org: OrgTables(), families: ['F1', 'F2'])), LocalMediaStorage(st));
      expect(again.byRef(a.ref)?.name, 'p.png');
      expect(again.bytesOf(a.ref), isNotNull);
    });
    test('same file twice is not duplicated', () async {
      await fresh();
      final a = (await lib.upload(sec1, png(), fileName: 'p.png', spec: spec1)).valueOrNull!;
      final b = (await lib.upload(asst1, png(), fileName: 'other.png', spec: spec1)).valueOrNull!;
      expect(b.id, a.id);
      expect(lib.browse(sec1, source: MediaSourceType.uploaded).length, 1);
    });
    test('secretary adds an external URL; it stays external', () async {
      await fresh();
      final r = await lib.addUrl(sec1, 'https://example.com/images/product.jpg', spec: spec1);
      expect(r.valueOrNull!.source, MediaSourceType.external);
      expect(r.valueOrNull!.ref, 'https://example.com/images/product.jpg');
      expect((await lib.addUrl(sec1, 'not a url', spec: spec1)).isErr, true);
    });
    test('assistant selects an existing bundled image', () async {
      await fresh();
      final bundled = lib.browse(asst1, category: MediaCategory.products);
      expect(bundled, isNotEmpty);
      expect(lib.select(asst1, bundled.first.id).isOk, true);
    });
    test('servant (select_existing only) can reuse but not upload', () async {
      await fresh();
      final a = lib.browse(srv1).first;
      expect(lib.select(srv1, a.id).isOk, true);
    });
    test('rejected upload leaves existing content untouched', () async {
      await fresh();
      final a = (await lib.upload(sec1, png(), fileName: 'p.png', spec: spec1)).valueOrNull!;
      final bad = await lib.replace(sec1, a.id, Uint8List.fromList('<html>'.codeUnits), fileName: 'x.png', spec: spec1);
      expect(bad.isErr, true);
      expect(lib.bytesOf(a.ref)!.length, png().length);
    });
    test('replace keeps id and reference so usages do not break', () async {
      await fresh();
      final a = (await lib.upload(sec1, png(), fileName: 'p.png', spec: spec1)).valueOrNull!;
      final r = await lib.replace(sec1, a.id, jpg(), fileName: 'new.jpg', spec: spec1);
      expect(r.valueOrNull!.ref, a.ref);
      expect(lib.byRef(a.ref)!.mime, 'image/jpeg');
    });
    test('bundled assets cannot be replaced or deleted', () async {
      await fresh();
      final b = lib.browse(admin).firstWhere((e) => e.source == MediaSourceType.bundled);
      expect((await lib.replace(admin, b.id, png(), fileName: 'a.png', spec: spec1)).isErr, true);
      expect((await lib.delete(admin, b.id)).isErr, true);
    });
  });

  group('family isolation', () {
    test('another family never sees or selects private media', () async {
      await fresh();
      final a = (await lib.upload(sec1, png(), fileName: 'p.png', spec: spec1)).valueOrNull!;
      expect(lib.browse(sec2, source: MediaSourceType.uploaded), isEmpty);
      expect(lib.select(sec2, a.id).isErr, true);
      expect(lib.browse(sec1, source: MediaSourceType.uploaded).length, 1);
      expect(lib.browse(admin, source: MediaSourceType.uploaded).length, 1);
    });
    test('another family cannot replace, rename or delete it', () async {
      await fresh();
      final a = (await lib.upload(sec1, png(), fileName: 'p.png', spec: spec1)).valueOrNull!;
      expect((await lib.replace(sec2, a.id, jpg(), fileName: 'x.jpg', spec: spec1)).isErr, true);
      expect((await lib.update(sec2, a.id, name: 'hacked')).isErr, true);
      expect((await lib.delete(sec2, a.id)).isErr, true);
      expect(lib.byRef(a.ref)!.name, 'p.png');
    });
    test('a secretary cannot upload into another family', () async {
      await fresh();
      final r = await lib.upload(sec1, png(), fileName: 'p.png', spec: const MediaFieldSpec(feature: 'x', familyId: 'F2'));
      expect(r.isErr, true);
    });
    test('admin without a family uploads shared media; others cannot', () async {
      await fresh();
      final a = (await lib.upload(admin, png(), fileName: 'shared.png', spec: const MediaFieldSpec(feature: 'x'))).valueOrNull!;
      expect(a.isShared, true);
      expect(lib.browse(sec1, source: MediaSourceType.uploaded).length, 1);
      expect(lib.browse(sec2, source: MediaSourceType.uploaded).length, 1);
      expect((await lib.delete(sec1, a.id)).isErr, true); // needs manage_shared_assets
      expect((await lib.upload(sec1, jpg(), fileName: 's.jpg', spec: spec1, shared: true)).isErr, true);
    });
  });

  group('usages and safe delete', () {
    test('an image in use cannot be deleted; after removal it can', () async {
      await fresh();
      final a = (await lib.upload(sec1, png(), fileName: 'p.png', spec: spec1)).valueOrNull!;
      await lib.syncUsages(feature: 'shop.product', entityId: 'P1', refs: [a.ref], familyId: 'F1');
      expect(lib.usagesOf(a.ref).length, 1);
      expect((await lib.delete(sec1, a.id)).isErr, true);
      expect(lib.byRef(a.ref), isNotNull);
      await lib.syncUsages(feature: 'shop.product', entityId: 'P1', refs: const [], familyId: 'F1');
      expect((await lib.delete(sec1, a.id)).isOk, true);
      expect(lib.byRef(a.ref), isNull);
      expect(lib.bytesOf(a.ref), isNull);
    });
    test('removing a reference from one feature keeps a shared image used elsewhere', () async {
      await fresh();
      final a = (await lib.upload(admin, png(), fileName: 's.png', spec: const MediaFieldSpec(feature: 'x'))).valueOrNull!;
      await lib.syncUsages(feature: 'shop.product', entityId: 'P1', refs: [a.ref]);
      await lib.syncUsages(feature: 'season.theme', entityId: 'T1', refs: [a.ref]);
      await lib.syncUsages(feature: 'shop.product', entityId: 'P1', refs: const []);
      expect(lib.byRef(a.ref), isNotNull);
      expect(lib.usagesOf(a.ref).single.feature, 'season.theme');
      expect((await lib.delete(admin, a.id)).isErr, true);
    });
    test('replaceUsages rebuilds one feature/family from real data', () async {
      await fresh();
      await lib.replaceUsages(feature: 'shop.product', familyId: 'F1', refsByEntity: {'P1': ['a', 'b'], 'P2': ['a']});
      expect(lib.usagesOf('a').length, 2);
      await lib.replaceUsages(feature: 'shop.product', familyId: 'F1', refsByEntity: {'P1': ['b']});
      expect(lib.usagesOf('a'), isEmpty);
      expect(lib.usagesOf('b').length, 1);
    });
    test('audit trail is recorded and scoped', () async {
      await fresh();
      await lib.upload(sec1, png(), fileName: 'p.png', spec: spec1);
      expect(lib.auditFor(sec1).length, 1);
      expect(lib.auditFor(sec2), isEmpty);
      expect(lib.auditFor(admin).length, 1);
    });
  });
}
