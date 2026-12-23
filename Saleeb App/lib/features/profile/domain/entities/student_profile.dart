import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';

class Guardian extends Equatable {
  const Guardian({
    required this.name,
    required this.phone,
    required this.relation,
  });

  final String name;
  final String phone;
  final String relation;

  @override
  List<Object?> get props => [name, phone, relation];
}

class Achievement extends Equatable {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.unlocked,
  });

  final String id;
  final String title;
  final String description;

  /// Icon key: calendar, star, book, heart, trophy.
  final String icon;
  final bool unlocked;

  @override
  List<Object?> get props => [id, title, description, icon, unlocked];
}

class StudentProfile extends Equatable {
  const StudentProfile({
    required this.id,
    required this.fullName,
    required this.displayName,
    required this.phone,
    required this.gradeName,
    required this.className,
    required this.familyName,
    required this.churchName,
    required this.points,
    required this.achievements,
    this.avatar,
    this.birthDate,
    this.confessionFather,
    this.talents = const [],
    this.guardian,
    this.bio = '',
    this.bioEn = '',
    this.gradeNameEn = '',
    this.classNameEn = '',
    this.familyNameEn = '',
    this.confessionFatherEn = '',
  });

  final String id;
  final String fullName;
  final String displayName;
  final String phone;
  final String gradeName;
  final String className;
  final String familyName;
  final String churchName;
  final int points;
  final List<Achievement> achievements;
  final String? avatar;
  final DateTime? birthDate;
  final String? confessionFather;
  final List<String> talents;
  final Guardian? guardian;

  /// Additive English copies; empty falls back to the Arabic/base value.
  final String bio;
  final String bioEn;
  final String gradeNameEn;
  final String classNameEn;
  final String familyNameEn;
  final String confessionFatherEn;

  String get displayBio => localizedText(bio, bioEn);
  String get displayGradeName => localizedText(gradeName, gradeNameEn);
  String get displayClassName => localizedText(className, classNameEn);
  String get displayFamilyName => localizedText(familyName, familyNameEn);
  String get displayConfessionFather => localizedText(confessionFather ?? '', confessionFatherEn);

  int get unlockedCount => achievements.where((a) => a.unlocked).length;

  @override
  List<Object?> get props => [
    id,
    fullName,
    displayName,
    phone,
    gradeName,
    className,
    familyName,
    churchName,
    points,
    achievements,
    avatar,
    birthDate,
    confessionFather,
    talents,
    guardian,
  ];
}

/// Editable fields.
class ProfileUpdate extends Equatable {
  const ProfileUpdate({
    required this.fullName,
    this.birthDate,
    this.confessionFather,
    this.talents = const [],
    this.confessionFatherEn,
    this.bio,
    this.bioEn,
  });

  final String fullName;
  final DateTime? birthDate;
  final String? confessionFather;
  final List<String> talents;
  final String? confessionFatherEn;
  final String? bio;
  final String? bioEn;

  @override
  List<Object?> get props => [fullName, birthDate, confessionFather, talents, confessionFatherEn, bio, bioEn];
}
