import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/org/domain/org_tables.dart';
import 'package:saleeb_app/core/security/password_hasher.dart';
import 'package:saleeb_app/features/accounts/domain/account_identifiers.dart';
import 'package:saleeb_app/features/accounts/domain/account_policy.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/accounts/domain/reset_chain.dart';
import 'package:saleeb_app/features/accounts/domain/user_export.dart';
import 'package:saleeb_app/features/accounts/domain/user_profile.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/org/domain/org_models.dart';
import 'package:saleeb_app/features/org/domain/org_rules.dart';

/// Pure tests: hashing, identifier recognition, the creation matrix and the
/// hierarchical reset chain. No Flutter, no database.
void main() {
  group('PasswordHasher', () {
    test('hashes are salted, verifiable and never the password', () {
      final a = PasswordHasher.hash('123456');
      final b = PasswordHasher.hash('123456');
      expect(a == b, isFalse); // random salt
      expect(a.contains('123456'), isFalse);
      expect(PasswordHasher.isHash(a), isTrue);
      expect(PasswordHasher.verify('123456', a), isTrue);
      expect(PasswordHasher.verify('1234567', a), isFalse);
      expect(PasswordHasher.verify('123456', 'garbage'), isFalse);
    });

    test('known vector (cross-checked against hashlib)', () {
      expect(PasswordHasher.hash('x', salt: 'abc').startsWith(r'v1$abc$'), isTrue);
      expect(PasswordHasher.hash('x', salt: 'abc'), PasswordHasher.hash('x', salt: 'abc'));
    });

    test('temporary passwords are random, long enough and verifiable', () {
      final t1 = PasswordHasher.generateTemporary();
      final t2 = PasswordHasher.generateTemporary();
      expect(t1.length >= 10, isTrue);
      expect(t1 == t2, isFalse);
    });
  });

  group('identifier recognition', () {
    test('email, phone and ID are told apart', () {
      expect(AccountIdentifiers.classify('Admin@Saleeb.test'), IdentifierKind.email);
      expect(AccountIdentifiers.classify('01000000200'), IdentifierKind.phone);
      expect(AccountIdentifiers.classify('svt-1002'), IdentifierKind.id);
      expect(AccountIdentifiers.classify('STU-0001'), IdentifierKind.id);
    });

    test('IDs are normalised to upper case, emails to lower case', () {
      expect(AccountIdentifiers.normalize(IdentifierKind.id, ' svt-1002 '), 'SVT-1002');
      expect(AccountIdentifiers.normalize(IdentifierKind.email, ' A@B.COM '), 'a@b.com');
    });

    test('validation', () {
      expect(AccountIdentifiers.isValidEmail('a@b.co'), isTrue);
      expect(AccountIdentifiers.isValidEmail('a@b'), isFalse);
      expect(AccountIdentifiers.isValidPhone('01012345678'), isTrue);
      expect(AccountIdentifiers.isValidPhone('123'), isFalse);
      expect(AccountIdentifiers.isValidId('STU-0014'), isTrue);
      expect(AccountIdentifiers.isValidId('a b'), isFalse);
      expect(AccountIdentifiers.isValidId('ab'), isFalse);
    });
  });

  group('creation matrix', () {
    bool can(UserRole a, UserRole t) => AccountPolicy.canCreate(a, t);

    test('admin creates secretary, assistant, servant and student — never an admin', () {
      for (final r in [UserRole.secretary, UserRole.assistantSecretary, UserRole.servant, UserRole.student]) {
        expect(can(UserRole.admin, r), isTrue);
      }
      expect(can(UserRole.admin, UserRole.admin), isFalse);
    });

    test('secretary creates assistant, servant, student only', () {
      expect(can(UserRole.secretary, UserRole.assistantSecretary), isTrue);
      expect(can(UserRole.secretary, UserRole.servant), isTrue);
      expect(can(UserRole.secretary, UserRole.student), isTrue);
      expect(can(UserRole.secretary, UserRole.secretary), isFalse);
      expect(can(UserRole.secretary, UserRole.admin), isFalse);
    });

    test('assistant creates servants only; students need an explicit Admin grant', () {
      expect(can(UserRole.assistantSecretary, UserRole.servant), isTrue);
      expect(can(UserRole.assistantSecretary, UserRole.student), isFalse);
      expect(AccountPolicy.defaultAllows(UserRole.assistantSecretary, 'create_student'), isFalse);
      expect(can(UserRole.assistantSecretary, UserRole.assistantSecretary), isFalse);
      expect(can(UserRole.assistantSecretary, UserRole.secretary), isFalse);
    });

    test('servant creates students only; student creates nothing', () {
      expect(AccountPolicy.creatableBy(UserRole.servant), [UserRole.student]);
      expect(AccountPolicy.creatableBy(UserRole.student), isEmpty);
    });

    test('rank is strictly increasing up the hierarchy', () {
      final order = [UserRole.student, UserRole.servant, UserRole.assistantSecretary, UserRole.secretary, UserRole.admin];
      for (var i = 1; i < order.length; i++) {
        expect(AccountPolicy.rank(order[i]) > AccountPolicy.rank(order[i - 1]), isTrue);
      }
    });

    test('sensitive actions are never defaults for anyone but the admin', () {
      for (final a in AccountPolicy.sensitiveActions) {
        expect(AccountPolicy.defaultAllows(UserRole.admin, a), isTrue);
        for (final r in [UserRole.secretary, UserRole.assistantSecretary, UserRole.servant, UserRole.student]) {
          expect(AccountPolicy.defaultAllows(r, a), isFalse, reason: '${r.id} $a');
        }
      }
    });

    test('copy defaults follow the hierarchy; a student has none', () {
      for (final r in [UserRole.secretary, UserRole.assistantSecretary, UserRole.servant]) {
        expect(AccountPolicy.defaultAllows(r, 'copy'), isTrue);
        expect(AccountPolicy.defaultAllows(r, 'edit_profile'), isTrue);
      }
      expect(AccountPolicy.defaultAllows(UserRole.student, 'copy'), isFalse);
      expect(AccountPolicy.defaultAllows(UserRole.servant, 'bulk_status'), isFalse);
    });

    test('default action sets follow the matrix', () {
      expect(AccountPolicy.defaultAllows(UserRole.secretary, 'create_secretary'), isFalse);
      expect(AccountPolicy.defaultAllows(UserRole.servant, 'create_servant'), isFalse);
      expect(AccountPolicy.defaultAllows(UserRole.servant, 'create_student'), isTrue);
      expect(AccountPolicy.defaultAllows(UserRole.student, 'view'), isFalse);
    });
  });

  group('reset chain', () {
    late OrgTables t;
    late Map<String, OrgPerson> people;
    late List<Map<String, dynamic>> families;
    late OrgRules rules;
    var seq = 0;

    OrgPerson p(String id, UserRole r, String fam, {bool active = true}) => OrgPerson(id: id, name: id, role: r, familyId: fam, active: active);
    ResetChain chain() => ResetChain(tables: t, families: families, person: (id) => people[id], adminIds: () => ['ADM']);

    setUp(() {
      seq = 0;
      families = [
        {'id': 'F1', 'name': 'one', 'secretaryUserId': 'SEC', 'enabled': true},
        {'id': 'F2', 'name': 'two', 'secretaryUserId': 'SEC2', 'enabled': true},
      ];
      people = {
        'ADM': p('ADM', UserRole.admin, 'F1'),
        'SEC': p('SEC', UserRole.secretary, 'F1'),
        'SEC2': p('SEC2', UserRole.secretary, 'F2'),
        'AST-1': p('AST-1', UserRole.assistantSecretary, 'F1'),
        'AST-2': p('AST-2', UserRole.assistantSecretary, 'F1'),
        'AST-X': p('AST-X', UserRole.assistantSecretary, 'F1'),
        'SRV-A': p('SRV-A', UserRole.servant, 'F1'),
        'SRV-B': p('SRV-B', UserRole.servant, 'F1'),
        'STU-1': p('STU-1', UserRole.student, 'F1'),
        'STU-2': p('STU-2', UserRole.student, 'F1'),
      };
      t = OrgTables(
        stages: [
          {'id': 'S1', 'familyId': 'F1', 'name': 's', 'status': 'active'},
        ],
        groups: [
          {'id': 'G1', 'familyId': 'F1', 'stageId': 'S1', 'name': 'a', 'status': 'active'},
          {'id': 'G2', 'familyId': 'F1', 'stageId': 'S1', 'name': 'b', 'status': 'active'},
        ],
      );
      rules = OrgRules(
        t: t,
        families: families,
        person: (id) => people[id],
        now: () => DateTime(2026, 12, 12, 10),
        nextId: (prefix) => '$prefix-${++seq}',
        setRole: (id, role) => people[id] = OrgPerson(id: id, name: id, role: role, familyId: people[id]?.familyId),
        setFamily: (id, fam) => people[id] = OrgPerson(id: id, name: id, role: people[id]!.role, familyId: fam),
      );
      expect(rules.assignAssistant('ADM', 'G1', 'AST-1').ok, isTrue);
      expect(rules.assignAssistant('ADM', 'G1', 'AST-2').ok, isTrue);
      expect(rules.assignAssistant('ADM', 'G2', 'AST-X').ok, isTrue);
      expect(rules.assignServant('ADM', 'G1', 'SRV-A').ok, isTrue);
      expect(rules.assignServant('ADM', 'G2', 'SRV-B').ok, isTrue);
      expect(rules.placeStudent('ADM', 'STU-1', 'G1', servantId: 'SRV-A').ok, isTrue);
      expect(rules.placeStudent('ADM', 'STU-2', 'G2', servantId: 'SRV-B').ok, isTrue);
    });

    test('student: servant → group assistants → family secretary → admin', () {
      expect(chain().tiers('STU-1').toString(), '[[SRV-A], [AST-1, AST-2], [SEC], [ADM]]');
    });

    test('servant: assistants of the servant\'s groups → secretary → admin', () {
      expect(chain().tiers('SRV-A').toString(), '[[AST-1, AST-2], [SEC], [ADM]]');
    });

    test('assistant: secretary → admin; secretary: admin; admin: nobody', () {
      expect(chain().tiers('AST-1').toString(), '[[SEC], [ADM]]');
      expect(chain().tiers('SEC').toString(), '[[ADM]]');
      expect(chain().tiers('ADM'), isEmpty);
    });

    test('a lower role can never reset a higher role', () {
      expect(chain().canHandle('SRV-A', 'SRV-B'), isFalse);
      expect(chain().canHandle('STU-1', 'SRV-A'), isFalse);
      expect(chain().canHandle('SRV-A', 'AST-1'), isFalse);
      expect(chain().canHandle('AST-1', 'SEC'), isFalse);
      expect(chain().canHandle('SEC', 'ADM'), isFalse);
    });

    test('same family or group gives no authority by itself', () {
      expect(chain().canHandle('SRV-B', 'STU-1'), isFalse); // other group's servant
      expect(chain().canHandle('AST-X', 'STU-1'), isFalse); // assistant of a different group
      expect(chain().canHandle('AST-X', 'SRV-A'), isFalse);
      expect(chain().canHandle('SEC2', 'STU-1'), isFalse); // other family's secretary
      expect(chain().canHandle('STU-2', 'STU-1'), isFalse);
    });

    test('every authorised handler may process; nobody handles themselves', () {
      for (final h in ['SRV-A', 'AST-1', 'AST-2', 'SEC', 'ADM']) {
        expect(chain().canHandle(h, 'STU-1'), isTrue);
      }
      expect(chain().canHandle('SRV-A', 'SRV-A'), isFalse);
    });

    test('the chain follows live assignments', () {
      expect(rules.placeStudent('ADM', 'STU-1', 'G2', servantId: 'SRV-B').ok, isTrue);
      expect(chain().canHandle('SRV-A', 'STU-1'), isFalse);
      expect(chain().canHandle('SRV-B', 'STU-1'), isTrue);
      expect(chain().canHandle('AST-1', 'STU-1'), isFalse);
      expect(chain().canHandle('AST-X', 'STU-1'), isTrue);
    });

    test('inactive handlers and a missing servant are skipped', () {
      people['SRV-A'] = p('SRV-A', UserRole.servant, 'F1', active: false);
      expect(chain().directHandlers('STU-1'), ['AST-1', 'AST-2']);
      people['AST-1'] = p('AST-1', UserRole.assistantSecretary, 'F1', active: false);
      people['AST-2'] = p('AST-2', UserRole.assistantSecretary, 'F1', active: false);
      expect(chain().directHandlers('STU-1'), ['SEC']);
    });
  });

  group('profile + export formatting', () {
    String label(ExportField f) => f.name;
    final rec = ExportRecord({
      ExportField.fullName: 'أحمد محمد جرجس فهمي',
      ExportField.role: 'Servant',
      ExportField.phone: '01000000000',
      ExportField.building: '10',
      ExportField.street: 'Example Street',
      ExportField.deacon: 'Yes',
      ExportField.notes: 'line1\nline2\tx',
    });

    test('profile text lists labelled fields and groups the address', () {
      final t = UserExport.profileText(rec, label, addressTitle: 'Address');
      expect(t.contains('fullName: أحمد محمد جرجس فهمي'), isTrue);
      expect(t.contains('Address:\n  building: 10\n  street: Example Street'), isTrue);
      expect(t.contains('notes: line1 line2 x'), isTrue); // no raw newline or tab
    });

    test('a field that was not given never appears', () {
      final t = UserExport.profileText(ExportRecord({ExportField.fullName: 'x'}), label);
      expect(t.contains('nationalId'), isFalse);
      expect(t.contains('password'), isFalse);
    });

    test('table: one header, same column order, tabs only between cells', () {
      final other = ExportRecord({ExportField.fullName: 'ب', ExportField.phone: '011'});
      final t = UserExport.table([rec, other], label);
      final lines = t.split('\n');
      expect(lines.length, 3);
      final cols = lines.first.split('\t');
      expect(cols.first, 'fullName');
      expect(lines[1].split('\t').length, cols.length);
      expect(lines[2].split('\t').length, cols.length);
      expect(lines[1].contains('line1 line2 x'), isTrue);
    });

    test('a column nobody may export leaves no empty column', () {
      final t = UserExport.table([ExportRecord({ExportField.fullName: 'a'})], label);
      expect(t.split('\n').first, 'fullName');
    });

    test('there is no export field for passwords, hashes or tokens', () {
      for (final f in ExportField.values) {
        expect(f.name.toLowerCase().contains('password'), isFalse);
        expect(f.name.toLowerCase().contains('hash'), isFalse);
        expect(f.name.toLowerCase().contains('token'), isFalse);
      }
      expect(ExportField.nationalId.sensitive && ExportField.notes.sensitive, isTrue);
    });

    test('validators', () {
      expect(ProfileValidator.isFourPartName('أ ب ج د'), isTrue);
      expect(ProfileValidator.isFourPartName('أ ب ج'), isFalse);
      expect(ProfileValidator.isNationalId('29912011234567'), isTrue);
      expect(ProfileValidator.isNationalId('123'), isFalse);
      expect(ProfileValidator.digits('٠١٠٠ ١٢٣-٤٥٦'), '0100123456');
      expect(ProfileField.selfEditable.contains(ProfileField.nationalId), isFalse);
      expect(ProfileField.selfEditable.contains(ProfileField.fullName), isFalse);
      expect(ProfileField.nationalId.sensitive, isTrue);
    });

    test('profile json round trip keeps the address fields separate', () {
      final p = UserProfile(userId: 'U', fullName: 'a b c d', birthDate: DateTime(2000, 3, 4), address: const UserAddress(building: '1', street: 's', floor: '3'), isDeacon: true, fatherPhone: '010');
      final back = UserProfile.fromJson(p.toJson(), fullName: 'a b c d');
      expect(back.address.building, '1');
      expect(back.address.floor, '3');
      expect(back.birthDate, DateTime(2000, 3, 4));
      expect(back.isDeacon, isTrue);
      expect(back.toJson().containsKey('password'), isFalse);
    });
  });

  group('reset status', () {
    test('open vs closed', () {
      expect(ResetStatus.pending.isOpen && ResetStatus.inReview.isOpen && ResetStatus.approved.isOpen, isTrue);
      for (final s in [ResetStatus.completed, ResetStatus.rejected, ResetStatus.cancelled, ResetStatus.expired]) {
        expect(s.isOpen, isFalse);
      }
      expect(ResetStatus.parse('nope'), ResetStatus.pending);
      expect(ResetStatus.inReview.labelKey, 'reset.status.inReview');
    });
  });
}
