import 'package:shared_models/src/product.dart';
import 'package:supabase/supabase.dart';

class ProductRepository {
  ProductRepository(this._supabase);
  final SupabaseClient _supabase;
  static const String _tableName = 'products';

  // validates inputs before inserting — price and quantity can't go negative
  Future<Product> createProduct({
    required String id,
    required String wholesalerId,
    String? businessId,
    required String name,
    required double price,
    required int quantity,
    String? category,
    String? description,
    String? brand,
    int? minimumOrder,
    double? discount,
    bool? isAvailable,
    String? imageUrl,
    DateTime? createdAt,
  }) async {
    if (name.trim().isEmpty) throw Exception('Product name cannot be empty.');
    if (price < 0) throw Exception('Product price cannot be negative.');
    if (quantity < 0) throw Exception('Stock quantity cannot be negative.');

    final data = await _supabase
        .from(_tableName)
        .insert({
          'id': id,
          'wholesaler_id': wholesalerId,
          if (businessId != null) 'business_id': businessId,
          'name': name,
          if (category != null) 'category': category,
          if (description != null) 'description': description,
          if (brand != null) 'brand': brand,
          'price': price,
          'quantity': quantity,
          if (minimumOrder != null) 'minimumOrder': minimumOrder,
          if (discount != null) 'discount': discount,
          if (isAvailable != null) 'isAvailable': isAvailable,
          if (imageUrl != null) 'imageUrl': imageUrl,
          if (createdAt != null) 'created_at': createdAt.toUtc().toIso8601String(),
        })
        .select()
        .maybeSingle();

    if (data == null) {
      throw Exception('Failed to create product record.');
    }

    return Product.fromJson(data);
  }

  // paginated fetch for a specific wholesaler's products
  Future<List<Product>> fetchProducts(
      {int page = 0, int pageSize = 3, required String wholesaler_id}) async {
    final from = page * pageSize;
    final to = from + pageSize - 1;

    final List<dynamic> response = await _supabase
        .from('products')
        .select()
        .eq('wholesaler_id', wholesaler_id)
        .range(from, to);
    final data = response.cast<Map<String, dynamic>>();
    return data.map(Product.fromJson).toList();
  }

  // admin-side: fetch all products regardless of wholesaler
  Future<List<Product>> fetchAllProducts(
      {int page = 0, int pageSize = 10}) async {
    final from = page * pageSize;
    final to = from + pageSize - 1;

    final List<dynamic> response =
        await _supabase.from('products').select().range(from, to);
    final data = response.cast<Map<String, dynamic>>();
    return data.map(Product.fromJson).toList();
  }

  // patch only the fields that were passed in
  Future<Product?> updateProduct({
    required String id,
    String? newName,
    String? newCategory,
    String? newDescription,
    String? newBrand,
    String? newUnit,
    double? newPrice,
    int? newQuantity,
    int? newMinimumOrder,
    double? newDiscount,
    bool? newIsAvailable,
    String? newImageUrl,
  }) async {
    final updates = {
      if (newName != null) 'name': newName,
      if (newCategory != null) 'category': newCategory,
      if (newDescription != null) 'description': newDescription,
      if (newBrand != null) 'brand': newBrand,
      if (newPrice != null) 'price': newPrice,
      if (newQuantity != null) 'quantity': newQuantity,
      if (newMinimumOrder != null) 'minimumOrder': newMinimumOrder,
      if (newDiscount != null) 'discount': newDiscount,
      if (newIsAvailable != null) 'isAvailable': newIsAvailable,
      if (newImageUrl != null) 'imageUrl': newImageUrl,
    };

    if (updates.isEmpty) return null;

    final data = await _supabase
        .from(_tableName)
        .update(updates)
        .eq('id', id)
        .select()
        .maybeSingle();

    if (data == null) {
      throw Exception('Product with ID $id not found for update.');
    }

    return Product.fromJson(data);
  }

  // hard delete by id
  Future<void> deleteProduct(String id) async {
    await _supabase.from(_tableName).delete().eq('id', id);
  }

  // full-text search on product name, paginated
  Future<List<Product>> search_for_product(
      {int page = 0, int pageSize = 3, required String keyword}) async {
    final from = page * pageSize;
    final to = from + pageSize - 1;

    final List<dynamic> responce = await _supabase
        .from(_tableName)
        .select()
        .textSearch('name', keyword)
        .range(from, to);
    final data = responce.cast<Map<String, dynamic>>();

    return data.map(Product.fromJson).toList();
  }

  // sorted high → low by price for a wholesaler
  Future<List<Product>> filterHighToLow(
      {int page = 0, int pageSize = 3, required String wholesaler_id}) async {
    final response = await _supabase
        .from(_tableName)
        .select()
        .eq('wholesaler_id', wholesaler_id)
        .order('price', ascending: false);

    final data = response.cast<Map<String, dynamic>>();
    return data.map(Product.fromJson).toList();
  }

  // sorted low → high by price for a wholesaler
  Future<List<Product>> filterLowToHigh(
      {int page = 0, int pageSize = 3, required String wholesaler_id}) async {
    final response = await _supabase
        .from(_tableName)
        .select()
        .eq('wholesaler_id', wholesaler_id)
        .order('price', ascending: true);

    final data = response.cast<Map<String, dynamic>>();
    return data.map(Product.fromJson).toList();
  }

  // total product count for a wholesaler
  Future<int> showTotalProduct({required String wholesalerid}) async {
    final res = await _supabase
        .from('products')
        .select('id')
        .eq('wholesaler_id', wholesalerid)
        .count(CountOption.exact);
    return res.count ?? 0;
  }
}
