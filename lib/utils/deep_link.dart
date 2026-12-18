/// Extracts the product id from links / routes such as
///   narxoz://store/product/12      (full deep link)
///   /product/12   /store/product/12 (route name given by the OS)
/// Returns null when the text is not a product link.
int? parseProductDeepLink(String? route) {
  if (route == null) return null;
  final match = RegExp(r'(?:^|/)products?/(\d+)(?:[/?#]|$)').firstMatch(route);
  return match == null ? null : int.tryParse(match.group(1)!);
}
