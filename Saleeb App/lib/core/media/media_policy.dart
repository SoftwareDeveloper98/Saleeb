import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Default `media.*` rights per role when nothing was granted explicitly.
/// (Explicit grants/denies and family policy are applied by `AccessEngine`.)
///
/// Uploading or linking is not the same as publishing content: the feature
/// that uses the image keeps its own permission.
abstract final class MediaPolicy {
  static const actions = ['view', 'upload', 'add_external_url', 'select_existing', 'replace', 'delete', 'reorder', 'manage_library', 'manage_shared_assets'];

  static const _secretary = {'view', 'upload', 'add_external_url', 'select_existing', 'replace', 'delete', 'reorder', 'manage_library'};
  static const _assistant = {'view', 'upload', 'add_external_url', 'select_existing', 'replace', 'reorder'};
  // Servants only reuse what exists unless they were explicitly granted more.
  static const _servant = {'view', 'select_existing'};

  static bool defaultAllows(UserRole role, String action) => switch (role) {
        UserRole.admin => true,
        UserRole.secretary => _secretary.contains(action),
        UserRole.assistantSecretary => _assistant.contains(action),
        UserRole.servant => _servant.contains(action),
        UserRole.student => false,
      };
}
