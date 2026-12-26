import 'dart:io';
import 'package:dio/dio.dart';
import 'storage_service.dart';

class SellerMarketplaceService {
  SellerMarketplaceService._();
  static final SellerMarketplaceService instance = SellerMarketplaceService._();

  static const String _base = 'https://api.iraqbid.net/api/seller-marketplace';
  static const String _uploadUrl = 'https://api.iraqbid.net/api/seller-marketplace/upload';

  late final Dio _dio = _buildDio();

  Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: _base,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 25),
        headers: {'Accept': 'application/json'},
      ),
    );
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await StorageService.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
    return dio;
  }

  static String resolveImageUrl(dynamic raw) {
    if (raw == null) return '';
    final s = raw.toString().trim();
    if (s.isEmpty) return '';
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    if (s.startsWith('/uploads/')) return 'https://api.iraqbid.net$s';
    return 'https://api.iraqbid.net/api/uploads/${s.replaceFirst(RegExp(r'^/+'), '')}';
  }

  static List<String> parseImages(dynamic images) {
    if (images == null) return [];
    if (images is List) {
      return images
          .map((e) => resolveImageUrl(e))
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [];
  }

  static String formatIqd(dynamic raw) {
    final numVal = (raw is num) ? raw.toDouble() : (double.tryParse('${raw ?? 0}') ?? 0.0);
    final rounded = numVal.round();
    final absStr = rounded.abs().toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return '${rounded < 0 ? '-' : ''}$absStr IQD';
  }

  static String extractError(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      return e.message ?? 'Request failed';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<List<Map<String, dynamic>>> fetchSellerBanners() async {
    try {
      final res = await _dio.get('/banners');
      final list = res.data?['data'];
      if (list is List) {
        return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<Map<String, dynamic>>> fetchListings({
    String? method,
    String? category,
    String? search,
    int? sellerId,
  }) async {
    final res = await _dio.get(
      '/listings',
      queryParameters: {
        if (method != null && method.isNotEmpty) 'method': method,
        if (category != null && category.isNotEmpty && category != 'All')
          'category': category,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (sellerId != null) 'seller_id': sellerId,
      },
    );
    final list = res.data?['data'];
    if (list is List) {
      return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  Future<Map<String, dynamic>> fetchListingDetail(int id) async {
    final res = await _dio.get('/listings/$id');
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    throw Exception('Listing not found');
  }

  Future<Map<String, dynamic>> fetchStore(int sellerId) async {
    final res = await _dio.get('/stores/$sellerId');
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    throw Exception('Store not found');
  }

  Future<Map<String, dynamic>> placeBid(int listingId, double amount) async {
    final res = await _dio.post('/listings/$listingId/bid', data: {'amount': amount});
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> getSellerAutoBid(int listingId) async {
    final res = await _dio.get('/listings/$listingId/auto-bid');
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return {'is_active': false, 'max_amount': null};
  }

  Future<Map<String, dynamic>> setSellerAutoBid(
    int listingId, {
    required bool isActive,
    double? maxAmount,
  }) async {
    final res = await _dio.post(
      '/listings/$listingId/auto-bid',
      data: {
        'is_active': isActive,
        if (maxAmount != null) 'max_amount': maxAmount,
      },
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> buyNow(int listingId) async {
    final res = await _dio.post('/listings/$listingId/buy-now');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> placeOffer(int listingId, double amount, {String? note}) async {
    final res = await _dio.post(
      '/listings/$listingId/offers',
      data: {'amount': amount, if (note != null && note.isNotEmpty) 'note': note},
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> fetchMyProfile() async {
    final res = await _dio.get('/my/profile');
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }

  Future<List<Map<String, dynamic>>> fetchMySellerBids() async {
    final res = await _dio.get('/my/bids');
    final list = res.data?['data'];
    if (list is List) {
      return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> fetchMySellerWishlist() async {
    final res = await _dio.get('/my/wishlist');
    final list = res.data?['data'];
    if (list is List) {
      return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  Future<bool> toggleSellerWishlist(int listingId) async {
    final res = await _dio.post('/listings/$listingId/wishlist');
    return res.data?['wishlisted'] == true;
  }

  Future<List<Map<String, dynamic>>> fetchMySellerWons() async {
    final res = await _dio.get('/my/wons');
    final list = res.data?['data'];
    if (list is List) {
      return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  Future<Map<String, dynamic>> fetchMyOverview() async {
    final res = await _dio.get('/my/overview');
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }

  Future<Map<String, Set<int>>> fetchClaimedCompanyWarehouseKeys() async {
    try {
      final res = await _dio.get(
        '/company-warehouse/claimed-orders',
        options: Options(validateStatus: (s) => s != null && s < 500),
      );
      if (res.statusCode == 200 && res.data is Map && res.data['success'] == true) {
        final data = res.data['data'];
        final rawOrders = (data is Map ? data['order_ids'] : null);
        final rawProducts = (data is Map ? data['product_ids'] : null);
        final orderIds = <int>{};
        final productIds = <int>{};
        if (rawOrders is List) {
          for (final v in rawOrders) {
            final parsed = int.tryParse(v.toString());
            if (parsed != null) orderIds.add(parsed);
          }
        }
        if (rawProducts is List) {
          for (final v in rawProducts) {
            final parsed = int.tryParse(v.toString());
            if (parsed != null) productIds.add(parsed);
          }
        }
        return {'order_ids': orderIds, 'product_ids': productIds};
      }
    } catch (_) {}
    return {'order_ids': <int>{}, 'product_ids': <int>{}};
  }

  Future<Map<String, dynamic>> claimWonItemForSellers({
    int? orderId,
    int? productId,
  }) async {
    final res = await _dio.post(
      '/company-warehouse/claim',
      data: {
        if (orderId != null) 'order_id': orderId,
        if (productId != null) 'product_id': productId,
      },
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    if (res.data is Map) {
      final map = Map<String, dynamic>.from(res.data as Map);
      map['statusCode'] = res.statusCode;
      return map;
    }
    return {
      'success': false,
      'statusCode': res.statusCode,
      'message': 'Unexpected response from server',
    };
  }

  Future<Map<String, dynamic>> createListing(Map<String, dynamic> payload) async {
    final res = await _dio.post('/my/listings', data: payload);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> cancelListing(int id) async {
    final res = await _dio.post('/my/listings/$id/cancel');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> respondToOffer(int listingId, int offerId, String action) async {
    final res = await _dio.post(
      '/my/listings/$listingId/offers/$offerId/respond',
      data: {'action': action},
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> updateDelivery(int listingId, String status, {String? note}) async {
    final res = await _dio.post(
      '/my/listings/$listingId/delivery',
      data: {'status': status, if (note != null && note.isNotEmpty) 'return_note': note},
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<String> uploadImage(File file) async {
    final token = await StorageService.getAccessToken();
    final formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(file.path),
    });
    final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 30), receiveTimeout: const Duration(seconds: 30)));
    final res = await dio.post(
      _uploadUrl,
      data: formData,
      options: Options(
        headers: {
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      ),
    );
    final data = res.data;
    if (data is Map) {
      final url = data['imageUrl'] ?? data['url'] ?? data['data']?['imageUrl'] ?? data['data']?['url'];
      if (url != null && url.toString().isNotEmpty) {
        return url.toString();
      }
    }
    throw Exception('Image upload did not return a URL');
  }
}

final sellerMarketplaceService = SellerMarketplaceService.instance;
