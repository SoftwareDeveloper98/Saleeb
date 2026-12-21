/// Routes of the family Shop management:
/// Dashboard → Shop → Select Family → Manage Shop.
abstract final class ShopAdminRoutes {
  static const hub = '/dash/shop';
  static String family(String id) => '/dash/shop/$id';
  static String section(String id, String section) => '/dash/shop/$id/$section';
}

/// Sections of the family workspace, in tab order.
const shopSections = ['overview', 'products', 'categories', 'offers', 'banners', 'inventory', 'orders', 'currency', 'distribution', 'transactions', 'analytics', 'permissions', 'audit'];
