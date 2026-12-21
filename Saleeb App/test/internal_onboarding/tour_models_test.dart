import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_models.dart';

AppUser u(String id, UserRole role, {String? family}) => AppUser(id: id, role: role, fullName: id, displayName: id, phone: '0100', familyId: family);

void main() {
  const slide = TourSlide(id: 's1', titleAr: 'عنوان', titleEn: 'Title');
  const seasonalSlide = TourSlide(id: 'n1', titleEn: 'Christmas');

  test('audience is the union of roles, families and users; empty = everyone', () {
    const all = TourCampaign(id: 'a', slides: [slide]);
    expect(all.targets(u('X', UserRole.student)), isTrue);
    const byRole = TourCampaign(id: 'b', roles: ['servant']);
    expect(byRole.targets(u('X', UserRole.servant)), isTrue);
    expect(byRole.targets(u('X', UserRole.student)), isFalse);
    const byGroup = TourCampaign(id: 'c', groupIds: ['CLS-PREP1-A']);
    expect(byGroup.targets(u('X', UserRole.student, family: 'FAM-001'), groups: {'CLS-PREP1-A'}), isTrue);
    expect(byGroup.targets(u('X', UserRole.student, family: 'FAM-001'), groups: {'CLS-PREP1-B'}), isFalse);
    expect(byGroup.targets(u('X', UserRole.student, family: 'FAM-001')), isFalse);
    const byUser = TourCampaign(id: 'd', userIds: ['STU-9'], roles: ['servant']);
    expect(byUser.targets(u('STU-9', UserRole.student)), isTrue);
    expect(byUser.targets(u('STU-8', UserRole.student)), isFalse);
  });

  test('schedule window and enabled flag', () {
    final c = TourCampaign(id: 'a', startsAt: DateTime(2026, 12, 1), endsAt: DateTime(2026, 12, 31));
    expect(c.isActiveAt(DateTime(2026, 12, 15)), isTrue);
    expect(c.isActiveAt(DateTime(2026, 11, 30)), isFalse);
    expect(c.isActiveAt(DateTime(2027, 1, 1)), isFalse);
    expect(c.copyWith(enabled: false).isActiveAt(DateTime(2026, 12, 15)), isFalse);
  });

  test('seasonal slides replace defaults only when enabled and non-empty', () {
    const c = TourCampaign(id: 'a', slides: [slide], seasonal: {'nativity': SeasonalSlides(slides: [seasonalSlide]), 'lent': SeasonalSlides(enabled: false, slides: [seasonalSlide])});
    expect(c.slidesFor('nativity').first.id, 'n1');
    expect(c.slidesFor('lent').first.id, 's1');
    expect(c.slidesFor('easter').first.id, 's1');
    expect(c.slidesFor('nativity', seasonalOn: false).first.id, 's1');
    expect(c.slidesFor(null).first.id, 's1');
  });

  test('config round trips through JSON and carries the kind id', () {
    const cfg = TourConfig(
      forcedSeasonId: 'easter',
      campaigns: [
        TourCampaign(id: 'a', trigger: TourTrigger.featureOpen, featureRoute: '/shared/events', frequency: TourFrequency.interval, intervalDays: 3, roles: ['student'], priority: 5, slides: [slide]),
      ],
    );
    final json = cfg.toJson();
    expect(json['kind'], 'internal_in_app');
    final back = TourConfig.fromJson(json);
    final c = back.campaigns.single;
    expect(c.trigger, TourTrigger.featureOpen);
    expect(c.featureRoute, '/shared/events');
    expect(c.frequency, TourFrequency.interval);
    expect(c.intervalDays, 3);
    expect(back.forcedSeasonId, 'easter');
    expect(back == cfg, isTrue);
  });

  test('tolerant parsing ignores broken entries', () {
    final cfg = TourConfig.fromJson({'campaigns': [{'id': ''}, 5, {'id': 'ok', 'trigger': 'weird', 'slides': [{'id': ''}, {'id': 's'}]}]});
    expect(cfg.campaigns.length, 1);
    expect(cfg.campaigns.single.trigger, TourTrigger.afterLogin);
    expect(cfg.campaigns.single.slides.length, 1);
  });

  test('new campaign ids never collide', () {
    const cfg = TourConfig(campaigns: [TourCampaign(id: 'tour_1'), TourCampaign(id: 'tour_2')]);
    expect(cfg.newCampaignId(), 'tour_3');
  });
}
