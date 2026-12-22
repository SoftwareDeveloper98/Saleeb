import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart';

/// Pure rules of the Community + Reels interaction engine (no Flutter needed).
void main() {
  const f1 = 'FAM-001';
  const f2 = 'FAM-002';

  StudentPublishGrant grant(String student, {String family = f1, bool community = false, bool reels = false}) =>
      StudentPublishGrant(id: 'G-$family-$student', familyId: family, studentId: student, community: community, reels: reels);

  CommentCategory cat(String id, {String family = f1, CommentScope scope = CommentScope.both, bool active = true, int order = 0}) =>
      CommentCategory(id: id, familyId: family, nameAr: id, nameEn: id, emoji: '🙂', order: order, active: active, scope: scope);

  PredefinedComment tpl(String id, String cat, {String family = f1, bool active = true, int order = 0}) =>
      PredefinedComment(id: id, familyId: family, categoryId: cat, textAr: 'ar-$id', textEn: 'en-$id', emoji: '✨', order: order, active: active);

  group('who may publish', () {
    test('students are off by default for posts and Reels', () {
      expect(PublishRules.studentMay(ContentKind.community, const [], 'STU-1', f1), isFalse);
      expect(PublishRules.studentMay(ContentKind.reel, const [], 'STU-1', f1), isFalse);
    });

    test('the two switches are independent', () {
      final g = [grant('STU-1', community: true)];
      expect(PublishRules.studentMay(ContentKind.community, g, 'STU-1', f1), isTrue);
      expect(PublishRules.studentMay(ContentKind.reel, g, 'STU-1', f1), isFalse);
    });

    test('a per-student record beats the family default, both ways', () {
      final g = [grant(StudentPublishGrant.familyDefault, community: true, reels: true), grant('STU-1')];
      expect(PublishRules.studentMay(ContentKind.community, g, 'STU-1', f1), isFalse); // turned off for him
      expect(PublishRules.studentMay(ContentKind.community, g, 'STU-2', f1), isTrue); // default applies
    });

    test('revoking takes effect at once', () {
      var g = [grant('STU-1', community: true)];
      expect(PublishRules.studentMay(ContentKind.community, g, 'STU-1', f1), isTrue);
      g = [grant('STU-1')];
      expect(PublishRules.studentMay(ContentKind.community, g, 'STU-1', f1), isFalse);
    });

    test('a grant of another family never counts', () {
      final g = [grant('STU-1', family: f2, community: true), grant(StudentPublishGrant.familyDefault, family: f2, community: true)];
      expect(PublishRules.studentMay(ContentKind.community, g, 'STU-1', f1), isFalse);
    });

    test('role defaults: students have nothing, servants cannot manage students', () {
      for (final a in CommunityPerm.all) {
        expect(CommunityPerm.defaultAllows(UserRole.student, a), isFalse, reason: a);
        expect(CommunityPerm.defaultAllows(UserRole.admin, a), isTrue, reason: a);
        expect(CommunityPerm.defaultAllows(UserRole.secretary, a), isTrue, reason: a);
      }
      // the right exists by default but the family's grantRoles (secretary, assistant) gate the Servant role
      expect(CommunityPerm.defaultAllows(UserRole.servant, CommunityPerm.studentsCommunityCreate), isTrue);
      expect(const InteractionSettings(familyId: f1).mayGrantPublishing(UserRole.servant), isFalse);
      expect(const InteractionSettings(familyId: f1, grantRoles: {'servant'}).mayGrantPublishing(UserRole.servant), isTrue);
      expect(const InteractionSettings(familyId: f1).mayGrantPublishing(UserRole.student), isFalse);
      expect(CommunityPerm.defaultAllows(UserRole.servant, CommunityPerm.create), isTrue);
      expect(CommunityPerm.defaultAllows(UserRole.assistantSecretary, CommunityPerm.studentsReelsCreate), isTrue);
    });
  });

  group('predefined comments', () {
    final cats = [cat('C1', order: 1), cat('C2', order: 0), cat('CR', scope: CommentScope.reels, order: 2), cat('CC', scope: CommentScope.community, order: 2), cat('OFF', active: false), cat('EMPTY'), cat('X', family: f2)];
    final tpls = [tpl('T1', 'C1'), tpl('T2', 'C2'), tpl('TR', 'CR'), tpl('TC', 'CC'), tpl('TOFF', 'C1', active: false), tpl('TO', 'OFF'), tpl('TX', 'X', family: f2)];

    List<String> ids(ContentKind k, [String f = f1]) => [for (final c in CommentRules.choices(cats, tpls, k, f)) c.category.id];

    test('categories are ordered, active, same family; empty ones are dropped', () {
      expect(ids(ContentKind.community), ['C2', 'C1', 'CC']);
      expect(ids(ContentKind.reel), ['C2', 'C1', 'CR']);
    });

    test('scope keeps Community and Reels separate', () {
      expect(ids(ContentKind.community), isNot(contains('CR')));
      expect(ids(ContentKind.reel), isNot(contains('CC')));
    });

    test('families never see each other\'s categories', () {
      expect(ids(ContentKind.community, f2), ['X']);
      expect(ids(ContentKind.community), isNot(contains('X')));
    });

    test('a disabled template is not offered and cannot be sent', () {
      final c = CommentRules.choices(cats, tpls, ContentKind.community, f1).firstWhere((c) => c.category.id == 'C1');
      expect(c.comments.map((t) => t.id).toList(), ['T1']);
      expect(CommentRules.resolve('TOFF', cats, tpls, ContentKind.community, f1), isNull);
    });

    test('resolve refuses other family, other scope and unknown ids', () {
      expect(CommentRules.resolve('T1', cats, tpls, ContentKind.community, f1)?.id, 'T1');
      expect(CommentRules.resolve('TX', cats, tpls, ContentKind.community, f1), isNull);
      expect(CommentRules.resolve('TR', cats, tpls, ContentKind.community, f1), isNull);
      expect(CommentRules.resolve('TC', cats, tpls, ContentKind.reel, f1), isNull);
      expect(CommentRules.resolve('nope', cats, tpls, ContentKind.community, f1), isNull);
      expect(CommentRules.resolve('TO', cats, tpls, ContentKind.community, f1), isNull); // its category is off
    });

    test('a published comment keeps the text it was sent with', () {
      final t = tpl('T1', 'C1');
      final c = ContentComment(id: 'CC-1', familyId: f1, kind: ContentKind.community, contentId: 'P', userId: 'STU-1', predefinedId: t.id, textAr: t.snapshot(true), textEn: t.snapshot(false), createdAt: DateTime.utc(2026, 12, 13));
      final edited = t.copyWith(textAr: 'changed', textEn: 'changed');
      expect(c.textAr, t.snapshot(true));
      expect(c.textAr, isNot(edited.snapshot(true)));
    });

    test('validation', () {
      expect(cat('A').copyWith(nameAr: '', nameEn: '').validate(), 'comm.v.catName');
      expect(cat('A').copyWith(nameAr: 'x' * 41).validate(), 'comm.v.tooLong');
      expect(cat('A', family: '').validate(), 'comm.v.family');
      expect(tpl('A', 'C1').copyWith(textAr: '', textEn: '').validate(), 'comm.v.text');
      expect(tpl('A', 'C1').validate(), isNull);
    });
  });

  group('settings and reactions', () {
    test('every interaction defaults to on and can be switched per kind', () {
      const s = InteractionSettings(familyId: f1);
      for (final k in ContentKind.values) {
        for (final w in ['react', 'share', 'save', 'comment']) {
          expect(s.allows(k, w), isTrue);
        }
      }
      final off = s.copyWith(reelsShare: false);
      expect(off.allows(ContentKind.reel, 'share'), isFalse);
      expect(off.allows(ContentKind.community, 'share'), isTrue);
    });

    test('the default catalog has eight reactions and only active ones are allowed', () {
      const s = InteractionSettings(familyId: f1);
      expect(s.activeReactions.map((r) => r.id).toList(), containsAll(['like', 'love', 'happy', 'laugh', 'sad', 'angry', 'pray', 'clap']));
      final off = s.copyWith(reactions: [for (final r in s.reactions) r.id == 'angry' ? r.copyWith(active: false) : r]);
      expect(off.reactionAllowed('angry'), isFalse);
      expect(off.reactionAllowed('love'), isTrue);
      expect(off.reactionAllowed('made-up'), isFalse);
    });
  });
}
