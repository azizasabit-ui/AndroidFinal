import 'package:flutter/foundation.dart';

import '../models/product.dart';
import '../storage/local_store.dart';

class SavedLook {
  final String name;
  final Map<ProductCategory, Product> items;
  final int score;
  const SavedLook(this.name, this.items, this.score);
}

/// Favorites (bookmarks) + saved looks.
/// Favorites are written to disk on every change and restored on start.
class FavoritesProvider extends ChangeNotifier {
  final LocalStore _store;
  final Set<String> _favorites;
  final List<SavedLook> _looks = [];

  FavoritesProvider(this._store) : _favorites = _store.loadFavorites();

  List<SavedLook> get looks => List.unmodifiable(_looks);

  bool isFavorite(String id) => _favorites.contains(id);
  int get favoritesCount => _favorites.length;

  void toggleFavorite(String id) {
    if (!_favorites.add(id)) _favorites.remove(id);
    _store.saveFavorites(_favorites); // persist
    notifyListeners();
  }

  void saveLook(SavedLook look) {
    _looks.add(look);
    notifyListeners();
  }

  void deleteLook(SavedLook look) {
    _looks.remove(look);
    notifyListeners();
  }
}
