import 'package:dio/dio.dart';
import '../data/model/product_model.dart';

class ApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://dummyjson.com',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  // READ - Get products with pagination
  // limit = how many items per page, skip = how many to skip (for page 2, 3...)
  Future<List<Product>> getProducts({int limit = 10, int skip = 0}) async {
    try {
      final response = await _dio.get(
        '/products',
        queryParameters: {'limit': limit, 'skip': skip},
      );
      final List productsJson = response.data['products'];
      return productsJson.map((json) => Product.fromJson(json)).toList();
    } on DioException catch (e) {
      throw Exception('Failed to load products: ${e.message}');
    }
  }

  // SEARCH
  Future<List<Product>> searchProducts(String query) async {
    try {
      final response = await _dio.get(
        '/products/search',
        queryParameters: {'q': query},
      );
      final List productsJson = response.data['products'];
      return productsJson.map((json) => Product.fromJson(json)).toList();
    } on DioException catch (e) {
      throw Exception('Failed to search products: ${e.message}');
    }
  }

  // READ single product (for Detail screen)
  Future<Product> getProductById(int id) async {
    try {
      final response = await _dio.get('/products/$id');
      return Product.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception('Failed to load product: ${e.message}');
    }
  }

  // CREATE
  // Note: dummyjson.com doesn't actually save new data permanently,
  // but it DOES return a fake success response with a new id — good enough for CRUD demo.
  Future<Product> addProduct(Product product) async {
    try {
      final response = await _dio.post(
        '/products/add',
        data: product.toJson(),
      );
      return Product.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception('Failed to add product: ${e.message}');
    }
  }

  // UPDATE
  Future<Product> updateProduct(int id, Product product) async {
    try {
      final response = await _dio.put(
        '/products/$id',
        data: product.toJson(),
      );
      return Product.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception('Failed to update product: ${e.message}');
    }
  }

  // DELETE
  Future<bool> deleteProduct(int id) async {
    try {
      await _dio.delete('/products/$id');
      return true;
    } on DioException catch (e) {
      throw Exception('Failed to delete product: ${e.message}');
    }
  }
}