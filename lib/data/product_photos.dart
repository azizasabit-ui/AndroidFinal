import '../models/product.dart';

/// ============================================================
///  PRODUCT PHOTOS - the one place where you change pictures.
///
///  Format:   'product id': 'https://link-to-a-photo.jpg',
///
///  * Lines that start with // are empty slots: remove the // and
///    paste your own photo link to replace the drawing.
///  * Any line can be edited or deleted. If a product has no link
///    (or the link does not load), the app shows the drawn
///    illustration instead, so nothing ever breaks.
///  * Use a DIRECT image link (right click on a photo ->
///    "Copy image address"). Good free sources: unsplash.com,
///    pexels.com, pixabay.com, wikimedia.org.
///  * After editing press R (hot restart) or re-run the app.
/// ============================================================
const Map<String, String> kProductPhotos = {
  // 't1': 'PASTE_PHOTO_URL_HERE', // Oversize Black Hoodie
  't2': 'https://fakestoreapi.com/img/71-3HjGNDUL._AC_SY879._SX._UX._SY._UY_t.png', // Mens Slim Fit Premium T-Shirt
  't3': 'https://fakestoreapi.com/img/71li-ujtlUL._AC_UX679_t.png', // Mens Cotton Jacket
  // 't4': 'PASTE_PHOTO_URL_HERE', // Crimson Bomber Jacket
  't5': 'https://fakestoreapi.com/img/71YXzeOuslL._AC_UY879_t.png', // Mens Casual Slim Fit Shirt
  't6': 'https://fakestoreapi.com/img/71z3kpMAYsL._AC_UY879_t.png', // Womens Boat Neck V Top
  't7': 'https://fakestoreapi.com/img/81XH0e8fefL._AC_UY879_t.png', // Womens Faux Leather Moto Jacket
  't8': 'https://fakestoreapi.com/img/71HblAHs5xL._AC_UY879_-2t.png', // Womens Striped Rain Jacket
  // 'b1': 'PASTE_PHOTO_URL_HERE', // Slim Denim Jeans
  // 'b2': 'PASTE_PHOTO_URL_HERE', // Beige Chino Pants
  // 'b3': 'PASTE_PHOTO_URL_HERE', // Olive Cargo Pants
  // 'b4': 'PASTE_PHOTO_URL_HERE', // Black Skinny Jeans
  // 'b5': 'PASTE_PHOTO_URL_HERE', // Light Wash Jeans
  // 'b6': 'PASTE_PHOTO_URL_HERE', // Charcoal Cargo Pants
  // 'b7': 'PASTE_PHOTO_URL_HERE', // Khaki Chino Pants
  // 's1': 'PASTE_PHOTO_URL_HERE', // White Leather Sneakers
  // 's2': 'PASTE_PHOTO_URL_HERE', // Black Chelsea Boots
  // 's3': 'PASTE_PHOTO_URL_HERE', // Retro Runner Red
  // 's4': 'PASTE_PHOTO_URL_HERE', // Black Street Sneakers
  // 's5': 'PASTE_PHOTO_URL_HERE', // Tan Chelsea Boots
  // 's6': 'PASTE_PHOTO_URL_HERE', // Navy Runner
  'a1': 'https://cdn.dummyjson.com/products/images/mens-watches/Rolex%20Submariner%20Watch/thumbnail.png', // Steel Dive Watch
  'a2': 'https://fakestoreapi.com/img/81fPKd-2AYL._AC_SL1500_t.png', // Foldsack No. 1 Backpack
  // 'a3': 'PASTE_PHOTO_URL_HERE', // Gold Classic Watch
  // 'a4': 'PASTE_PHOTO_URL_HERE', // Black Daily Backpack
};

/// Photo link for a product (your link first, then the model's own).
String? photoUrlOf(Product p) {
  final custom = kProductPhotos[p.id]?.trim();
  if (custom != null && custom.isNotEmpty) return custom;
  return p.imageUrl;
}
