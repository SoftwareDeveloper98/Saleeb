import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/family_content/domain/content_access.dart';
import 'package:saleeb_app/features/home_config/domain/carousel_math.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';
import 'package:saleeb_app/features/home_config/domain/home_diff.dart';

AppUser u(String id, UserRole role, {String? family}) => AppUser(id: id, role: role, fullName: id, displayName: id, phone: '0100', familyId: family, churchId: 'CH-001');

HomeSection banners(List<HomeItem> items, {String id = 'b'}) => HomeSection(id: id, type: HomeSectionType.banner, items: items);

void main() {
  final now = DateTime.utc(2026, 12, 13, 10);

  group('banner schedule, audience and priority', () {
    final fast = HomeItem(id: 'fast', priority: 10, startsAt: DateTime.utc(2026, 11, 25), endsAt: DateTime.utc(2027, 1, 7), occasion: 'christmasFast');
    final epiphany = HomeItem(id: 'epi', priority: 1, startsAt: DateTime.utc(2027, 1, 10), endsAt: DateTime.utc(2027, 1, 20));
    final old = HomeItem(id: 'old', startsAt: DateTime.utc(2026, 9, 1), endsAt: DateTime.utc(2026, 9, 20));
    final staff = const HomeItem(id: 'staff', priority: 20, audience: ['servant']);
    final off = const HomeItem(id: 'off', enabled: false);
    final sec = banners([fast, epiphany, old, staff, off]);

    test('only active, in-window, audience-eligible banners show, highest priority first', () {
      expect([for (final i in sec.activeItems('student', now)) i.id], equals(['fast']));
      expect([for (final i in sec.activeItems('servant', now)) i.id], equals(['staff', 'fast']));
    });

    test('a scheduled banner becomes active at its start and disappears at its end', () {
      expect(sec.activeItems('student', DateTime.utc(2027, 1, 5)).map((i) => i.id).toList(), equals(['fast']));
      expect(sec.activeItems('student', DateTime.utc(2027, 1, 10)).map((i) => i.id).toList(), equals(['epi']));
      expect(sec.activeItems('student', DateTime.utc(2027, 1, 20)).map((i) => i.id).toList(), isEmpty);
    });

    test('equal priority keeps the configured order', () {
      final s = banners([const HomeItem(id: 'x'), const HomeItem(id: 'y'), const HomeItem(id: 'z')]);
      expect(s.activeItems('student', now).map((i) => i.id).toList(), equals(['x', 'y', 'z']));
    });

    test('no active banner leaves nothing to render', () {
      expect(banners([old]).activeItems('student', now), isEmpty);
    });
  });

  group('carousel math', () {
    test('auto slide wraps and a single banner stays put', () {
      expect(nextBannerIndex(0, 3), 1);
      expect(nextBannerIndex(2, 3), 0);
      expect(nextBannerIndex(0, 1), 0);
      expect(nextBannerIndex(0, 0), 0);
    });

    test('wider screens show more of the next banners', () {
      expect(carouselFraction(390), greaterThan(carouselFraction(700)));
      expect(carouselFraction(700), greaterThan(carouselFraction(1200)));
      expect(bannerRatio('banner'), greaterThan(bannerRatio('wide')));
    });
  });

  group('settings and json', () {
    test('settings round trip and typed accessors fall back', () {
      final s = const HomeSection(id: 'o', type: HomeSectionType.offers).withSetting(HomeSettings.maxItems, 3).withSetting(HomeSettings.featuredIds, ['SF-1']).withSetting(HomeSettings.countdown, false);
      final back = HomeConfig.fromJson(HomeConfig([s]).toJson()).sections.single;
      expect(back.num_(HomeSettings.maxItems, 6), 3);
      expect(back.flag(HomeSettings.countdown, true), isFalse);
      expect(back.list(HomeSettings.featuredIds), ['SF-1']);
      expect(back.flag(HomeSettings.viewAll, false), isFalse);
      expect(back.withSetting(HomeSettings.maxItems, null).num_(HomeSettings.maxItems, 6), 6);
    });

    test('season banner settings default to everything shown and can switch parts off', () {
      const s = HomeSection(id: 'season', type: HomeSectionType.seasonBanner);
      expect(s.flag(HomeSettings.showImage, true), isTrue);
      final t = s.withSetting(HomeSettings.showImage, false).withSetting(HomeSettings.linkKinds, ['readings']);
      final back = HomeConfig.fromJson(HomeConfig([t]).toJson()).sections.single;
      expect(back.flag(HomeSettings.showImage, true), isFalse);
      expect(back.list(HomeSettings.linkKinds), ['readings']);
      expect(HomeDiff.neededActions(HomeConfig([s]), HomeConfig([t])), {'edit'});
    });

    test('banner fields round trip', () {
      final i = HomeItem(id: 'i', titleAr: 'ع', ctaEn: 'Go', route: 'shop', priority: 4, occasion: 'epiphany', themeId: 'christmas', audience: const ['student'], startsAt: DateTime.utc(2026, 1, 1), endsAt: DateTime.utc(2026, 2, 1));
      final back = HomeItem.fromJson(i.toJson());
      expect(back.toJson().toString(), i.toJson().toString());
    });

    test('stamping gives every section and item the family; a client claim is overwritten', () {
      final c = HomeConfig([banners([const HomeItem(id: 'x', familyId: 'FAM-002')]).copyWith(familyId: 'FAM-002')]).stamped('FAM-001');
      expect(c.sections.single.familyId, 'FAM-001');
      expect(c.sections.single.items.single.familyId, 'FAM-001');
    });
  });

  group('what a change needs (HomeDiff)', () {
    final base = HomeConfig([
      const HomeSection(id: 'v', type: HomeSectionType.verse),
      banners([const HomeItem(id: 'b1', titleEn: 'A'), const HomeItem(id: 'c1', occasion: 'christmasFast')]),
      const HomeSection(id: 'o', type: HomeSectionType.offers),
    ]);

    test('reordering needs only reorder', () {
      expect(HomeDiff.neededActions(base, base.move(0, 2)), {'reorder'});
    });

    test('toggling needs only toggle', () {
      expect(HomeDiff.neededActions(base, base.withSection(base.sections[0].copyWith(enabled: false))), {'toggle'});
    });

    test('editing a banner needs manage_banners, an occasion banner needs manage_campaigns', () {
      final b = base.sections[1];
      final plain = base.withSection(b.copyWith(items: [b.items[0].copyWith(titleEn: 'B'), b.items[1]]));
      expect(HomeDiff.neededActions(base, plain), {'manage_banners'});
      final camp = base.withSection(b.copyWith(items: [b.items[0], b.items[1].copyWith(titleEn: 'new')]));
      expect(HomeDiff.neededActions(base, camp), {'manage_campaigns'});
    });

    test('the offers section needs manage_offers, a time window needs schedule', () {
      final o = base.sections[2];
      expect(HomeDiff.neededActions(base, base.withSection(o.withSetting(HomeSettings.maxItems, 2))), {'manage_offers'});
      expect(HomeDiff.neededActions(base, base.withSection(o.copyWith(startsAt: DateTime.utc(2027)))), {'schedule'});
    });

    test('adding and deleting need add and delete; plain edits need edit', () {
      expect(HomeDiff.neededActions(base, base.add(const HomeSection(id: 'n', type: HomeSectionType.custom))), {'add'});
      expect(HomeDiff.neededActions(base, base.remove('v')), {'delete'});
      expect(HomeDiff.neededActions(base, base.withSection(base.sections[0].copyWith(titleEn: 'x'))), {'edit'});
    });

    test('only banner changes may be published with publish_banners', () {
      final b = base.sections[1];
      final changed = base.withSection(b.copyWith(items: [b.items[0].copyWith(titleEn: 'B'), b.items[1]]));
      expect(HomeDiff.onlyBanners(base, changed), isTrue);
      expect(HomeDiff.onlyBanners(base, changed.withSection(changed.sections[0].copyWith(titleEn: 'x'))), isFalse);
      expect(HomeDiff.onlyBanners(base, changed.move(0, 2)), isFalse);
      expect(HomeDiff.onlyBanners(base, base), isFalse);
    });
  });

  group('role defaults and family reach', () {
    final access = FamilyContentAccess(AuthorizationService());
    final admin = u('ADM', UserRole.admin);
    final sec = u('SEC', UserRole.secretary, family: 'FAM-001');
    final ast = u('AST', UserRole.assistantSecretary, family: 'FAM-001');
    final srv = u('SRV', UserRole.servant, family: 'FAM-001');
    final stu = u('STU', UserRole.student, family: 'FAM-001');

    test('secretary manages everything in their own family, nothing in another', () {
      for (final a in ['reorder', 'toggle', 'manage_banners', 'manage_offers', 'manage_campaigns', 'schedule', 'publish', 'preview']) {
        expect(access.can(sec, homeModule, a, 'FAM-001'), isTrue, reason: a);
        expect(access.can(sec, homeModule, a, 'FAM-002'), isFalse, reason: a);
      }
      expect(access.can(admin, homeModule, 'publish', 'FAM-002'), isTrue);
    });

    test('assistant has no banner, offer, schedule or publish rights unless granted', () {
      for (final a in ['manage_banners', 'manage_campaigns', 'manage_offers', 'schedule', 'publish', 'publish_banners', 'reorder']) {
        expect(access.can(ast, homeModule, a, 'FAM-001'), isFalse, reason: a);
      }
      expect(access.can(ast, homeModule, 'edit', 'FAM-001'), isTrue);
    });

    test('servant gets nothing automatically beyond viewing, adding and previewing', () {
      expect(access.can(srv, homeModule, 'edit', 'FAM-001'), isFalse);
      expect(access.can(srv, homeModule, 'publish', 'FAM-001'), isFalse);
      expect(access.can(srv, homeModule, 'preview', 'FAM-001'), isTrue);
    });

    test('students never manage', () {
      for (final a in ContentPolicy.homeActions) {
        expect(access.can(stu, homeModule, a, 'FAM-001'), isFalse, reason: a);
      }
    });

    test('an explicit grant lets an assistant manage banners but still not publish them, and never another family', () {
      final authz = AuthorizationService()..load(PermissionGrants(users: {'AST': {homeModule: const ModuleGrant(actions: {'manage_banners': GrantEffect.allow})}}));
      final a = FamilyContentAccess(authz);
      expect(a.can(ast, homeModule, 'manage_banners', 'FAM-001'), isTrue);
      expect(a.can(ast, homeModule, 'publish_banners', 'FAM-001'), isFalse);
      expect(a.can(ast, homeModule, 'manage_banners', 'FAM-002'), isFalse);
    });

    test('an explicit deny beats the role default', () {
      final authz = AuthorizationService()..load(PermissionGrants(users: {'SEC': {homeModule: const ModuleGrant(actions: {'reorder': GrantEffect.deny})}}));
      expect(FamilyContentAccess(authz).can(sec, homeModule, 'reorder', 'FAM-001'), isFalse);
    });
  });
}
