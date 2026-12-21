import 'package:equatable/equatable.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Public, display-only facts about a person (never includes phone/password).
class PersonInfo extends Equatable {
  const PersonInfo({
    required this.id,
    required this.name,
    required this.displayName,
    required this.role,
    this.avatar,
    this.classId,
    this.familyId,
    this.churchId,
  });

  final String id;
  final String name;
  final String displayName;
  final UserRole role;
  final String? avatar;
  final String? classId;
  final String? familyId;
  final String? churchId;

  bool get isStudent => role.isStudent;

  @override
  List<Object?> get props => [id, role, name];
}
