import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../data/model/product_model.dart';
import '../services/api_service.dart';

class ProductProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final Box<Product> _productBox = Hive.box<Product>('productsBox');

  List<Product> _products = [];
  List<Product> _searchResults = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isSearching = false;
  String? _errorMessage;

  int _skip = 0;
  final int _limit = 10;
  bool _hasMore = true;

  // Getters
  List<Product> get products => _isSearching ? _searchResults : _products;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isSearching => _isSearching;
  String? get errorMessage => _errorMessage;
  bool get hasMore => _hasMore;

  // Load first page (also called on Pull-to-Refresh)
  Future<void> fetchProducts({bool refresh = false}) async {
    if (refresh) {
      _skip = 0;
      _hasMore = true;
      _products = [];
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _apiService.getProducts(limit: _limit, skip: _skip);

      _products = result;
      _skip += _limit;

      if (result.length < _limit) _hasMore = false;

      // Save to local cache (Hive) for offline access
      await _productBox.clear();
      for (var product in _products) {
        await _productBox.put(product.id, product);
      }
    } catch (e) {
      // No internet / API failed -> load from local cache
      if (_productBox.isNotEmpty) {
        _products = _productBox.values.toList();
        _errorMessage = 'Showing offline data. Could not connect to server.';
      } else {
        _errorMessage = 'Failed to load products. Please check your internet connection.';
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  // Load next page (infinite scroll / load more)
  Future<void> loadMoreProducts() async {
    if (_isLoadingMore || !_hasMore) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final result = await _apiService.getProducts(limit: _limit, skip: _skip);
      _products.addAll(result);
      _skip += _limit;

      if (result.length < _limit) _hasMore = false;

      for (var product in result) {
        await _productBox.put(product.id, product);
      }
    } catch (e) {
      // Silently fail on load-more, keep existing data
    }

    _isLoadingMore = false;
    notifyListeners();
  }

  // Search
  Future<void> searchProducts(String query) async {
    if (query.trim().isEmpty) {
      _isSearching = false;
      notifyListeners();
      return;
    }

    _isSearching = true;
    _isLoading = true;
    notifyListeners();

    try {
      _searchResults = await _apiService.searchProducts(query);
      _errorMessage = null;
    } catch (e) {
      // Fallback: search inside local cache
      _searchResults = _productBox.values
          .where((p) => p.title.toLowerCase().contains(query.toLowerCase()))
          .toList();
    }

    _isLoading = false;
    notifyListeners();
  }

  void clearSearch() {
    _isSearching = false;
    _searchResults = [];
    notifyListeners();
  }

  // CREATE
  // Tries the real API first (dummyjson.com). If the API call fails
  // (CORS on web, network issue, or the fake API being unreliable),
  // we still save the product locally so CRUD always works from the
  // user's point of view — matching the "read-only API -> local CRUD" spec.
  Future<void> addProduct(Product product) async {
    Product finalProduct = product;

    try {
      finalProduct = await _apiService.addProduct(product);
    } catch (e) {
      debugPrint('API add failed, saving locally instead: $e');
      finalProduct = product.copyWith(
        id: DateTime.now().millisecondsSinceEpoch % 1000000,
      );
    }

    _products.insert(0, finalProduct);
    await _productBox.put(finalProduct.id, finalProduct);
    notifyListeners();
  }

  // UPDATE
  Future<void> updateProduct(Product product) async {
    Product finalProduct = product;

    try {
      finalProduct = await _apiService.updateProduct(product.id, product);
    } catch (e) {
      debugPrint('API update failed, updating locally instead: $e');
      finalProduct = product;
    }

    final index = _products.indexWhere((p) => p.id == product.id);
    if (index != -1) {
      _products[index] = finalProduct;
    }
    await _productBox.put(finalProduct.id, finalProduct);
    notifyListeners();
  }

  // DELETE
  Future<void> deleteProduct(int id) async {
    try {
      await _apiService.deleteProduct(id);
    } catch (e) {
      debugPrint('API delete failed, deleting locally instead: $e');
    }

    _products.removeWhere((p) => p.id == id);
    await _productBox.delete(id);
    notifyListeners();
  }
}