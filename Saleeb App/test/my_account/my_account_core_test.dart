import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart';

void main() {
  final layout = ProfileLayout.defaults('FAM-001');
  final now = DateTime(2026, 12, 13);

  group('ProfileEditRules', () {
    test('picture and bio are editable', () {
      expect(ProfileEditRules.validate({AccountField.bio: 'مرحبا'}, layout, now: now), isNull);
      expect(ProfileEditRules.validate({AccountField.picture: ''}, layout, now: now), isNull);
    });
    test('protected fields are rejected', () {
      for (final k in ['family', 'stage', 'group', 'role', 'permissions', 'points', 'walletBalance', 'achievements', 'attendance']) {
        expect(ProfileEditRules.validate({k: 'x'}, layout, now: now), 'acct.err.protected', reason: k);
      }
    });
    test('bio longer than the family limit is rejected', () {
      expect(ProfileEditRules.validate({AccountField.bio: 'a' * (layout.bioMaxLength + 1)}, layout, now: now), isNotNull);
    });
    test('field the family disabled is rejected', () {
      final l = layout.copyWith(editable: {AccountField.bio});
      expect(ProfileEditRules.validate({AccountField.fullName: 'مينا ماجد'}, l, now: now), 'acct.err.disabled');
    });
    test('empty change is rejected', () {
      expect(ProfileEditRules.validate({}, layout, now: now), 'acct.err.nothing');
    });
  });

  group('ProfileLayout', () {
    test('json round trip keeps order, visibility and options', () {
      final l = layout.copyWith(bioMaxLength: 90, walletTransactions: false);
      final back = ProfileLayout.fromJson(l.toJson());
      expect(back.bioMaxLength, 90);
      expect(back.walletTransactions, false);
      expect(back.sections.map((s) => s.section).toList(), l.sections.map((s) => s.section).toList());
    });
    test('catalog keeps multiselect defaults, emojis and family-specific hobbies', () {
      final parsed = ProfileLayout.fromJson({
        'familyId': 'FAM-001',
        'talents': [Talent(id: 'custom_hobby', nameAr: 'خط عربي', nameEn: 'Calligraphy', emoji: '🖋️').toJson()],
      });
      expect(parsed.talents.where((t) => t.id == 'singing').single.label(true), 'غناء 🎤');
      expect(parsed.talents.where((t) => t.id == 'custom_hobby').single.label(false), 'Calligraphy 🖋️');
      expect(parsed.talents.length, greaterThan(30));
    });
    test('hidden sections are not visible', () {
      final l = layout.copyWith(sections: [for (final s in layout.completeSections) s.section == ProfileSection.friends ? s.copyWith(visible: false) : s]);
      expect(l.visibleSections.contains(ProfileSection.friends), false);
    });
    test('reordering is respected', () {
      final all = layout.completeSections;
      final l = layout.copyWith(sections: [...all.reversed]);
      expect(l.completeSections.first.section, all.last.section);
    });
    test('validate rejects bad bio limit', () {
      expect(layout.copyWith(bioMaxLength: 5).validate(), isNotNull);
    });
    test('families are independent objects', () {
      final a = ProfileLayout.defaults('FAM-001').copyWith(bioMaxLength: 60);
      final b = ProfileLayout.defaults('FAM-002');
      expect(a.bioMaxLength, 60);
      expect(b.bioMaxLength, isNot(60));
    });
  });

  group('FriendRules', () {
    Friendship f(String id, String a, String b, FriendshipStatus s) => Friendship(id: id, requesterId: a, receiverId: b, status: s, createdAt: now, updatedAt: now);
    final all = [
      f('1', 'A', 'B', FriendshipStatus.accepted),
      f('2', 'A', 'C', FriendshipStatus.accepted),
      f('3', 'D', 'B', FriendshipStatus.accepted),
      f('4', 'D', 'C', FriendshipStatus.accepted),
      f('5', 'E', 'A', FriendshipStatus.pending),
      f('6', 'A', 'F', FriendshipStatus.pending),
      f('7', 'G', 'A', FriendshipStatus.rejected),
      f('8', 'A', 'H', FriendshipStatus.cancelled),
    ];
    test('relations', () {
      expect(FriendRules.relation(all, 'A', 'B'), FriendRelation.friends);
      expect(FriendRules.relation(all, 'A', 'E'), FriendRelation.requestReceived);
      expect(FriendRules.relation(all, 'A', 'F'), FriendRelation.requestSent);
      expect(FriendRules.relation(all, 'A', 'G'), FriendRelation.requestRejected);
      expect(FriendRules.relation(all, 'A', 'H'), FriendRelation.requestCancelled);
      expect(FriendRules.relation(all, 'A', 'Z'), FriendRelation.notFriends);
    });
    test('mutual friends', () {
      expect(FriendRules.mutual(all, 'A', 'D').toSet(), {'B', 'C'});
    });
    test('friends list has no duplicates', () {
      final dup = [...all, f('9', 'B', 'A', FriendshipStatus.accepted)];
      final l = FriendRules.friendsOf(dup, 'A').toList();
      expect(l.toSet().length, l.length);
    });
  });

  group('Permissions and sections', () {
    test('defaults', () {
      expect(ProfileLayoutPerm.all.length, 5);
    });
    test('talents are not student-editable by default', () {
      expect(AccountField.defaults.contains(AccountField.talents), false);
    });
  });
}
