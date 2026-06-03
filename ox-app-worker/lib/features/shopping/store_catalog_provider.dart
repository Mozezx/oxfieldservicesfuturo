import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

class StoreProduct {
  const StoreProduct({
    required this.id,
    required this.name,
    required this.categoryName,
    this.brand,
    this.description,
    this.productCode,
    this.price,
    this.stock = 0,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String categoryName;
  final String? brand;
  final String? description;
  final String? productCode;
  final double? price;
  final int stock;
  final String? imageUrl;

  double get unitPrice => price ?? 0;
  bool get isPromo => unitPrice == 0;

  factory StoreProduct.fromJson(Map<String, dynamic> json) {
    final category = json['category'] as Map<String, dynamic>?;
    final rawPrice = json['price'];
    double? parsedPrice;
    if (rawPrice != null) {
      parsedPrice = double.tryParse(rawPrice.toString());
    }
    return StoreProduct(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      categoryName: category?['name'] as String? ?? '',
      brand: json['brand'] as String?,
      description: json['description'] as String?,
      productCode: json['productCode'] as String?,
      price: parsedPrice,
      stock: json['stock'] as int? ?? 0,
      imageUrl: json['imageUrl'] as String?,
    );
  }
}

final storeCatalogProvider =
    FutureProvider.autoDispose<List<StoreProduct>>((ref) async {
  final api = ref.read(apiClientProvider);
  final res = await api.dio.get(
    ApiEndpoints.tools,
    queryParameters: const {'catalog': 'true'},
  );
  final raw = res.data;
  if (raw is! List<dynamic>) return [];
  return raw
      .map((e) => StoreProduct.fromJson(e as Map<String, dynamic>))
      .toList();
});
