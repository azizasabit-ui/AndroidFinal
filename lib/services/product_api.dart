import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../cloud/models/product.dart';

/// A friendly error the UI can show directly.
class ApiException implements Exception {
  final String title;
  final String message;
  final int? statusCode;

  const ApiException({
    required this.title,
    required this.message,
    this.statusCode,
  });

  @override
  String toString() => '$title: $message';
}

/// Talks to the REST API. Knows nothing about widgets.
class ProductApi {
  static final Uri _url = Uri.parse('https://fakestoreapi.com/products');

  final http.Client _client;
  ProductApi({http.Client? client}) : _client = client ?? http.Client();

  Future<List<Product>> fetchProducts() async {
    final response = await _request(_url);

    switch (response.statusCode) {
      case 200:
        return _parse(response);
      case 404:
        throw const ApiException(
          title: 'Not found (404)',
          message: 'This endpoint does not exist on the server.',
          statusCode: 404,
        );
      default:
        if (response.statusCode >= 500) {
          throw ApiException(
            title: 'Server error (${response.statusCode})',
            message: 'The server is having problems. Please retry in a moment.',
            statusCode: response.statusCode,
          );
        }
        throw ApiException(
          title: 'Unexpected response (${response.statusCode})',
          message: 'The server answered with an unexpected status code.',
          statusCode: response.statusCode,
        );
    }
  }

  /// One product by id (used by deep links: narxoz://store/product/{id}).
  Future<Product> fetchProduct(int id) async {
    final response =
        await _request(Uri.parse('https://fakestoreapi.com/products/$id'));
    if (response.statusCode == 200) {
      try {
        final body = utf8.decode(response.bodyBytes).trim();
        if (body.isEmpty || body == 'null') throw const FormatException('empty');
        return Product.fromJson(jsonDecode(body) as Map<String, dynamic>);
      } catch (_) {
        throw ApiException(
          title: 'Product not found',
          message: 'There is no product with id $id.',
          statusCode: 404,
        );
      }
    }
    if (response.statusCode == 404) {
      throw ApiException(
        title: 'Product not found',
        message: 'There is no product with id $id.',
        statusCode: 404,
      );
    }
    if (response.statusCode >= 500) {
      throw ApiException(
        title: 'Server error (${response.statusCode})',
        message: 'The server is having problems. Please retry in a moment.',
        statusCode: response.statusCode,
      );
    }
    throw ApiException(
      title: 'Unexpected response (${response.statusCode})',
      message: 'The server answered with an unexpected status code.',
      statusCode: response.statusCode,
    );
  }

  /// GET with a 10 s timeout and friendly errors.
  Future<http.Response> _request(Uri url) async {
    try {
      return await _client.get(url).timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const ApiException(
        title: 'Connection timed out',
        message: 'The server did not answer within 10 seconds.',
      );
    } catch (_) {
      // no internet, Airplane mode, DNS failure, refused connection...
      throw const ApiException(
        title: 'No internet connection',
        message: 'Check Wi-Fi / mobile data (or turn off Airplane mode) '
            'and try again.',
      );
    }
  }

  List<Product> _parse(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) {
        throw const FormatException('Expected a JSON array');
      }
      return decoded
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ApiException(
        title: 'Unexpected data',
        message: 'The server returned data in an unknown format.\n($e)',
        statusCode: 200,
      );
    }
  }
}
