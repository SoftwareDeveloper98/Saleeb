import 'package:saleeb_app/features/accounts/domain/user_profile.dart';

/// Everything that can appear in a copy. Passwords, hashes and tokens are not
/// here and can never be added by a caller: there is simply no field for them.
enum ExportField {
  fullName,
  role,
  accountId,
  status,
  family,
  stage,
  group,
  secretary,
  assistants,
  servant,
  birthDate,
  phone,
  building,
  street,
  branchesFrom,
  landmark,
  floor,
  apartment,
  fatherPhone,
  motherPhone,
  confessionFather,
  confessionChurch,
  nationalId,
  deacon,
  attendance,
  serviceArea,
  notes;

  /// Needs the explicit `export_sensitive` permission on top of view rights.
  bool get sensitive => this == nationalId || this == notes;

  static const addressFields = [building, street, branchesFrom, landmark, floor, apartment];
}

/// One user as plain, already-permitted values. The repository only fills the
/// fields the actor may export, so the formatter cannot leak anything it was
/// not given.
class ExportRecord {
  const ExportRecord(this.values, {this.isStudent = false});

  final Map<ExportField, String> values;
  final bool isStudent;
}

typedef FieldLabel = String Function(ExportField field);

/// The localized words a copy needs. Built by the UI from the active language,
/// so the repository never touches a `BuildContext`.
class ExportTexts {
  const ExportTexts({required this.label, required this.role, required this.yesNo, required this.area, required this.status, this.addressTitle = 'Address'});

  final FieldLabel label;
  final String Function(String roleId) role;
  final String Function(bool) yesNo;
  final String Function(bool inside) area;
  final String Function(bool active) status;
  final String addressTitle;
}

/// Pure formatting of copies (no Flutter, fully testable).
abstract final class UserExport {
  /// Fields in the order they appear, for both formats.
  static const order = <ExportField>[
    ExportField.fullName,
    ExportField.role,
    ExportField.accountId,
    ExportField.status,
    ExportField.family,
    ExportField.stage,
    ExportField.group,
    ExportField.secretary,
    ExportField.assistants,
    ExportField.servant,
    ExportField.birthDate,
    ExportField.phone,
    ExportField.building,
    ExportField.street,
    ExportField.branchesFrom,
    ExportField.landmark,
    ExportField.floor,
    ExportField.apartment,
    ExportField.fatherPhone,
    ExportField.motherPhone,
    ExportField.confessionFather,
    ExportField.confessionChurch,
    ExportField.nationalId,
    ExportField.deacon,
    ExportField.attendance,
    ExportField.serviceArea,
    ExportField.notes,
  ];

  /// Readable multi-line block for one person.
  ///
  /// ```
  /// Full Name: …
  /// Address:
  ///   Building: 10
  /// ```
  static String profileText(ExportRecord r, FieldLabel label, {String addressTitle = 'Address'}) {
    final b = StringBuffer();
    var addressWritten = false;
    for (final f in order) {
      final v = r.values[f];
      if (v == null) continue;
      if (ExportField.addressFields.contains(f)) {
        if (!addressWritten) {
          b.writeln('$addressTitle:');
          addressWritten = true;
        }
        b.writeln('  ${label(f)}: ${_oneLine(v)}');
      } else {
        b.writeln('${label(f)}: ${_oneLine(v)}');
      }
    }
    return b.toString().trimRight();
  }

  /// Several people, separated by a blank line.
  static String profilesText(List<ExportRecord> rs, FieldLabel label, {String addressTitle = 'Address'}) => rs.map((r) => profileText(r, label, addressTitle: addressTitle)).join('\n\n');

  /// Tab-separated table with a header row, same column order for every row.
  /// Pastes straight into Excel / Google Sheets. Only columns that at least one
  /// record may export are included, so a hidden field leaves no empty column.
  static String table(List<ExportRecord> rs, FieldLabel label) {
    final cols = [for (final f in order) if (rs.any((r) => r.values.containsKey(f))) f];
    final b = StringBuffer()..writeln(cols.map((c) => _cell(label(c))).join('\t'));
    for (final r in rs) {
      b.writeln(cols.map((c) => _cell(r.values[c] ?? '')).join('\t'));
    }
    // Only the final newline goes: trimming tabs would drop trailing empty cells.
    return b.toString().replaceFirst(RegExp(r'\n+$'), '');
  }

  static String _oneLine(String v) => v.replaceAll(RegExp(r'\s*[\t\r\n]+\s*'), ' ').trim();

  /// A tab or newline inside a value would break the spreadsheet columns.
  static String _cell(String v) => v.replaceAll(RegExp(r'[\t\r\n]+'), ' ').trim();

  /// Values for the profile-derived fields.
  static Map<ExportField, String> profileValues(UserProfile p, {required bool student, required String Function(bool) yesNo, required String Function(bool) area, String Function(DateTime?)? date}) {
    String d(DateTime? v) => date != null ? date(v) : (v == null ? '' : '${v.day.toString().padLeft(2, '0')}/${v.month.toString().padLeft(2, '0')}/${v.year}');
    return {
      ExportField.birthDate: d(p.birthDate),
      ExportField.phone: p.phone,
      ExportField.building: p.address.building,
      ExportField.street: p.address.street,
      ExportField.branchesFrom: p.address.branchesFrom,
      ExportField.landmark: p.address.landmark,
      ExportField.floor: p.address.floor,
      ExportField.apartment: p.address.apartment,
      if (student) ExportField.fatherPhone: p.fatherPhone,
      if (student) ExportField.motherPhone: p.motherPhone,
      ExportField.confessionFather: p.confessionFather,
      ExportField.confessionChurch: p.confessionChurch,
      ExportField.deacon: yesNo(p.isDeacon),
      ExportField.attendance: yesNo(p.attendsRegularly),
      ExportField.serviceArea: area(p.inServiceArea),
    };
  }
}
