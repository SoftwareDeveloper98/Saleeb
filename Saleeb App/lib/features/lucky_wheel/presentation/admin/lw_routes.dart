/// Routes of the family Lucky Wheel area:
/// Dashboard → Lucky Wheel → Select Family → Manage Wheel.
abstract final class LwRoutes {
  static const hub = '/dash/wheel';
  static String family(String id) => '/dash/wheel/$id';
  static String section(String id, String section) => '/dash/wheel/$id/$section';
  static String editor(String wheelId) => '/dash/wheel-editor/$wheelId';
}

/// Sections of the family workspace, in tab order.
const lwSections = ['wheel', 'prizes', 'campaigns', 'limits', 'points', 'history', 'redemptions', 'analytics', 'audit'];
