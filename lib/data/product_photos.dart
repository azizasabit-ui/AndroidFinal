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
 't1': 'https://encrypted-tbn0.gstatic.com/shopping?q=tbn:ANd9GcSumW1dZXllyIu5SfuTziXbMwzh1UAeFb6xpNhSwr9tMV6yZTupGBN5c8qEblabAs34KpDU8cbXdr7ijw2ybLOPEW8LXCPNyo73pNVSwEhOZqZu0JBWLEzdSGcK44_Fs2Db7unuQeQ&usqp=CAc', // Oversize Black Hoodie
  't2': 'https://fakestoreapi.com/img/71-3HjGNDUL._AC_SY879._SX._UX._SY._UY_t.png', // Mens Slim Fit Premium T-Shirt
  't3': 'https://fakestoreapi.com/img/71li-ujtlUL._AC_UX679_t.png', // Mens Cotton Jacket
  't4': 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTE4CLroSnMImZd0dOwgx4q5BrpZTe5hPIT5cCvAEBq0Q&s=10', // Crimson Bomber Jacket
  't5': 'https://fakestoreapi.com/img/71YXzeOuslL._AC_UY879_t.png', // Mens Casual Slim Fit Shirt
  't6': 'https://fakestoreapi.com/img/71z3kpMAYsL._AC_UY879_t.png', // Womens Boat Neck V Top
  't7': 'https://fakestoreapi.com/img/81XH0e8fefL._AC_UY879_t.png', // Womens Faux Leather Moto Jacket
  't8': 'https://fakestoreapi.com/img/71HblAHs5xL._AC_UY879_-2t.png', // Womens Striped Rain Jacket
  'b1': 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQAgvxfTlfzT0uRvJjnr0ANjHA-A6VLQGr0fU9ATomcSw&s=10', // Slim Denim Jeans
  'b2': 'https://encrypted-tbn2.gstatic.com/shopping?q=tbn:ANd9GcRzJzW_ELMlNIL1h0RfsNDIq2cW5Fqy1AWlXkWc8syEK9pyBFXcKlm1CO9EimgWq8zLEzPx_oP0OSolDnsEsikjf0OES4mx6vJKFz-P9CyxgyWMhzh7FSkK2w&usqp=CAc', // Beige Chino Pants
  'b3': 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQkaOM6cejioP3-f4U45TXUnWYoPRZ-xXs6fZky1J3IiA&s=10', // Olive Cargo Pants
  'b4': 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcSzJnF7O5AZGVkTawLmSL0veysoZ02Fr5AT6uvdlOn3KA&s=10', // Black Skinny Jeans
  // 'b5': 'PASTE_PHOTO_URL_HERE', // Light Wash Jeans
  // 'b6': 'PASTE_PHOTO_URL_HERE', // Charcoal Cargo Pants
  // 'b7': 'PASTE_PHOTO_URL_HERE', // Khaki Chino Pants
  // 's1': 'PASTE_PHOTO_URL_HERE', // White Leather Sneakers
  // 's2': 'PASTE_PHOTO_URL_HERE', // Black Chelsea Boots
  // 's3': 'PASTE_PHOTO_URL_HERE', // Retro Runner Red
   's4': 'https://encrypted-tbn3.gstatic.com/shopping?q=tbn:ANd9GcS4vNAW3x_683jpYOcLZke9uavUfB6a6ib6klnFuSekGdEfxPetTlcdmma4V1OnW1GjZtyyAFgAgR_A3uZvuE1QtUmYktjUkyDLiW-PQPtKnEvAUj3Bw_KWzuHUu4qPiUEFdHTmwoNJwS8&usqp=CAc', // Black Street Sneakers
   's5': 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRmwNnkVLeVdXwaZ4QH73exdvsR2NUvGCa63OKtb1LmDg&s=10', // Tan Chelsea Boots
  // 's6': 'PASTE_PHOTO_URL_HERE', // Navy Runner
  'a1': 'https://cdn.dummyjson.com/products/images/mens-watches/Rolex%20Submariner%20Watch/thumbnail.png', // Steel Dive Watch
  'a2': 'https://fakestoreapi.com/img/81fPKd-2AYL._AC_SL1500_t.png', // Foldsack No. 1 Backpack
  // 'a3': 'PASTE_PHOTO_URL_HERE', // Gold Classic Watch
   'a4': 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQi0IU6mM18BiTDITzf3jseM_cIqJPbvsEfk8CNFUS20A&s=10', // Black Daily Backpack
};

/// Photo link for a product (your link first, then the model's own).
String? photoUrlOf(Product p) {
  final custom = kProductPhotos[p.id]?.trim();
  if (custom != null && custom.isNotEmpty) return custom;
  return p.imageUrl;
}
