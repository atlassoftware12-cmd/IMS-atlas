/// Route path and name constants for AtlasIMS.
abstract final class AppRoutes {
  static const String dashboard = '/dashboard';
  static const String pos = '/pos';
  static const String products = '/products';
  static const String productNew = '/products/new';
  static const String barcode = '/barcode';
  static const String inventory = '/inventory';
  static const String sales = '/sales';
  static const String settings = '/settings';
  static const String customers = '/customers';
  static const String purchases = '/purchases';

  static String productDetail(int id) => '/products/$id';
  static String productEdit(int id) => '/products/$id/edit';
}
