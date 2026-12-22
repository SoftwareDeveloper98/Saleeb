import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/entities/football_team_option.dart';

/// Authentication contract.
///
/// The mock implementation lives in `data/`. A future .NET implementation
/// (JWT + refresh token) implements the same interface.
abstract interface class AuthRepository {
  /// The user of the persisted session, or `null` when signed out.
  Future<Result<AppUser?>> restoreSession();

  /// [identifier] is the user's 14-digit National ID. No other identifier is accepted for login.
  Future<Result<AppUser>> logIn({
    required String identifier,
    required String password,
  });

  /// Changes the signed-in user's own password (and clears the
  /// "must change" flag of a temporary password).
  Future<Result<void>> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  });

  /// Submits a new student registration for review; it does not create a session.
  Future<Result<RegistrationReceipt>> register({
    required String fullName,
    required String phone,
    required String password,
    required String gradeId,
    required String groupId,
    required String egyptianFootballTeamId,
    required String internationalFootballTeamId,
    required String nationalId,
    required String fatherPhone,
    required String motherPhone,
    required String confessionFather,
    required String confessionChurch,
    required bool isDeacon,
    required bool outsideArea,
    String? whatsAppPhone,
    String? registrationNotes,
  });

  Future<Result<void>> logOut();

  Future<Result<List<GradeOption>>> getGrades();

  Future<Result<List<RegistrationGroup>>> getGroups(String gradeId);

  Future<Result<List<FootballTeamOption>>> getFootballTeams(String category);

  /// Re-reads the user (after a profile edit).
  Future<Result<AppUser>> refreshUser(String userId);

  /// Starts a password reset for [identifier] (phone, email or account id).
  /// Returns the one-time code only in demo flavors (a real backend sends it
  /// by SMS and returns `null`).
  Future<Result<String?>> requestPasswordReset(String identifier);

  /// Sets a new password when [code] matches the one issued for [identifier].
  Future<Result<void>> resetPassword({
    required String identifier,
    required String code,
    required String newPassword,
  });
}
