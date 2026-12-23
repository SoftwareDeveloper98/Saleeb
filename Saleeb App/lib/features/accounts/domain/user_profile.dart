import 'package:saleeb_app/core/l10n/l10n.dart';

/// A person's detailed address, kept as separate fields so each can be edited
/// and searched. [text] gives the readable combined form.
class UserAddress {
  const UserAddress({this.building = '', this.street = '', this.branchesFrom = '', this.landmark = '', this.floor = '', this.apartment = ''});

  final String building;
  final String street;
  final String branchesFrom;
  final String landmark;
  final String floor;
  final String apartment;

  bool get isEmpty => [building, street, branchesFrom, landmark, floor, apartment].every((e) => e.trim().isEmpty);

  UserAddress copyWith({String? building, String? street, String? branchesFrom, String? landmark, String? floor, String? apartment}) => UserAddress(
    building: building ?? this.building,
    street: street ?? this.street,
    branchesFrom: branchesFrom ?? this.branchesFrom,
    landmark: landmark ?? this.landmark,
    floor: floor ?? this.floor,
    apartment: apartment ?? this.apartment,
  );

  factory UserAddress.fromJson(Map<String, dynamic>? j) => UserAddress(
    building: '${j?['building'] ?? ''}',
    street: '${j?['street'] ?? ''}',
    branchesFrom: '${j?['branchesFrom'] ?? ''}',
    landmark: '${j?['landmark'] ?? ''}',
    floor: '${j?['floor'] ?? ''}',
    apartment: '${j?['apartment'] ?? ''}',
  );

  Map<String, dynamic> toJson() => {'building': building, 'street': street, 'branchesFrom': branchesFrom, 'landmark': landmark, 'floor': floor, 'apartment': apartment};
}

/// Personal data of any user. Credentials (password, hash, tokens) are **never**
/// part of this model: they live in the credential store.
class UserProfile {
  const UserProfile({
    required this.userId,
    this.fullName = '',
    this.birthDate,
    this.phone = '',
    this.nationalId = '',
    this.confessionFather = '',
    this.confessionChurch = '',
    this.isDeacon = false,
    this.attendsRegularly = true,
    this.inServiceArea = true,
    this.notes = '',
    this.address = const UserAddress(),
    this.fatherPhone = '',
    this.motherPhone = '',
    this.whatsAppPhone = '',
    this.serviceClass = '',
    this.serviceClassYear = '',
    this.talents = const [],
    this.confessionFatherEn = '',
    this.confessionChurchEn = '',
    this.bioEn = '',
  });

  final String userId;

  /// The four-part name (stored with the person record, edited here).
  final String fullName;
  final DateTime? birthDate;
  final String phone;
  final String nationalId;
  final String confessionFather;
  final String confessionChurch;
  final bool isDeacon;
  final bool attendsRegularly;
  final bool inServiceArea;
  final String notes;
  final UserAddress address;

  /// Additive English copies; empty falls back to the Arabic/base value.
  final String confessionFatherEn;
  final String confessionChurchEn;
  final String bioEn;

  String get displayConfessionFather => localizedText(confessionFather, confessionFatherEn);
  String get displayConfessionChurch => localizedText(confessionChurch, confessionChurchEn);
  String get displayBio => localizedText(notes, bioEn);

  /// Students only. Contact details, never a login identifier.
  final String fatherPhone;
  final String motherPhone;
  final String whatsAppPhone;
  final String serviceClass;
  final String serviceClassYear;
  final List<String> talents;

  /// Fields stored in `profiles.json` / overrides (the name is stored with the
  /// person record, so it is not duplicated here).
  Map<String, dynamic> toJson() => {
    'userId': userId,
    'birthDate': birthDate == null ? null : '${birthDate!.year.toString().padLeft(4, '0')}-${birthDate!.month.toString().padLeft(2, '0')}-${birthDate!.day.toString().padLeft(2, '0')}',
    'phone': phone,
    'nationalId': nationalId,
    'confessionFather': confessionFather,
    'confessionChurch': confessionChurch,
    'isDeacon': isDeacon,
    'attendsRegularly': attendsRegularly,
    'inServiceArea': inServiceArea,
    'notes': notes,
    'address': address.toJson(),
    'fatherPhone': fatherPhone,
    'motherPhone': motherPhone,
    'whatsAppPhone': whatsAppPhone,
    'serviceClass': serviceClass,
    'serviceClassYear': serviceClassYear,
    'talents': talents,
    'confessionFatherEn': confessionFatherEn,
    'confessionChurchEn': confessionChurchEn,
    'bioEn': bioEn,
  };

  factory UserProfile.fromJson(Map<String, dynamic> j, {String fullName = ''}) => UserProfile(
    userId: j['userId'] as String,
    fullName: fullName.isNotEmpty ? fullName : '${j['fullName4'] ?? ''}',
    birthDate: DateTime.tryParse('${j['birthDate'] ?? ''}'),
    phone: '${j['phone'] ?? ''}',
    nationalId: '${j['nationalId'] ?? ''}',
    confessionFather: '${j['confessionFather'] ?? ''}',
    confessionChurch: '${j['confessionChurch'] ?? ''}',
    isDeacon: j['isDeacon'] == true,
    attendsRegularly: j['attendsRegularly'] != false,
    inServiceArea: j['inServiceArea'] != false,
    notes: '${j['notes'] ?? ''}',
    address: UserAddress.fromJson(j['address'] as Map<String, dynamic>?),
    fatherPhone: '${j['fatherPhone'] ?? ''}',
    motherPhone: '${j['motherPhone'] ?? ''}',
    whatsAppPhone: '${j['whatsAppPhone'] ?? ''}',
    serviceClass: '${j['serviceClass'] ?? ''}',
    serviceClassYear: '${j['serviceClassYear'] ?? ''}',
    talents: [for (final t in (j['talents'] as List? ?? const [])) '$t'],
    confessionFatherEn: '${j['confessionFatherEn'] ?? ''}',
    confessionChurchEn: '${j['confessionChurchEn'] ?? ''}',
    bioEn: '${j['bioEn'] ?? ''}',
  );

  UserProfile copyWith({
    String? fullName,
    DateTime? birthDate,
    String? phone,
    String? nationalId,
    String? confessionFather,
    String? confessionChurch,
    bool? isDeacon,
    bool? attendsRegularly,
    bool? inServiceArea,
    String? notes,
    UserAddress? address,
    String? fatherPhone,
    String? motherPhone,
    String? whatsAppPhone,
    String? serviceClass,
    String? serviceClassYear,
    List<String>? talents,
    String? confessionFatherEn,
    String? confessionChurchEn,
    String? bioEn,
  }) => UserProfile(
    userId: userId,
    fullName: fullName ?? this.fullName,
    birthDate: birthDate ?? this.birthDate,
    phone: phone ?? this.phone,
    nationalId: nationalId ?? this.nationalId,
    confessionFather: confessionFather ?? this.confessionFather,
    confessionChurch: confessionChurch ?? this.confessionChurch,
    isDeacon: isDeacon ?? this.isDeacon,
    attendsRegularly: attendsRegularly ?? this.attendsRegularly,
    inServiceArea: inServiceArea ?? this.inServiceArea,
    notes: notes ?? this.notes,
    address: address ?? this.address,
    fatherPhone: fatherPhone ?? this.fatherPhone,
    motherPhone: motherPhone ?? this.motherPhone,
    whatsAppPhone: whatsAppPhone ?? this.whatsAppPhone,
    serviceClass: serviceClass ?? this.serviceClass,
    serviceClassYear: serviceClassYear ?? this.serviceClassYear,
    talents: talents ?? this.talents,
    confessionFatherEn: confessionFatherEn ?? this.confessionFatherEn,
    confessionChurchEn: confessionChurchEn ?? this.confessionChurchEn,
    bioEn: bioEn ?? this.bioEn,
  );
}

/// Profile fields, used for permission checks, change tracking and export.
enum ProfileField {
  fullName,
  birthDate,
  phone,
  nationalId,
  confessionFather,
  confessionChurch,
  isDeacon,
  attendsRegularly,
  inServiceArea,
  notes,
  address,
  fatherPhone,
  motherPhone,
  whatsAppPhone,
  serviceClass,
  serviceClassYear,
  talents;

  /// Needs an explicit permission to view or change (exporting needs another).
  bool get sensitive => this == nationalId;

  /// Students cannot edit account data themselves; changes go through their assigned servant.
  static const Set<ProfileField> selfEditable = {};
}

/// Field-level validation shared by the repository and the forms.
abstract final class ProfileValidator {
  static bool isFourPartName(String v) => v.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).length >= 4;

  static bool isNationalId(String v) => RegExp(r'^\d{14}$').hasMatch(v.trim());

  static bool isPhone(String v) => RegExp(r'^01[0-9]{9}$').hasMatch(v.trim());

  /// Arabic-Indic digits to ASCII, spaces/dashes removed, for phone and ID input.
  static String digits(String v) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final b = StringBuffer();
    for (final c in v.split('')) {
      final i = ar.indexOf(c);
      if (i >= 0) {
        b.write(i);
      } else if (RegExp(r'[0-9]').hasMatch(c)) {
        b.write(c);
      }
    }
    return b.toString();
  }
}
