import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class ApiService {
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(Constants.registerEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(Constants.loginEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updatePassword({
    required String email,
    required String newPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(Constants.updatePasswordEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'new_password': newPassword,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<List<dynamic>> getRestaurants() async {
    try {
      final response = await http.get(
        Uri.parse(Constants.getRestaurantsEndpoint),
      );
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return data['restaurants'];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<dynamic>> getMenus(int restaurantId) async {
    try {
      final response = await http.post(
        Uri.parse(Constants.getMenusEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'restaurant_id': restaurantId}),
      );
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return data['menus'];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> getUser(int userId) async {
    try {
      final response = await http.post(
        Uri.parse(Constants.getUserEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId}),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateProfile({
    required int userId,
    required String name,
    String? phone,
    String? address,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(Constants.updateProfileEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'name': name,
          'phone': phone ?? '',
          'address': address ?? '',
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> createOrder({
    required int userId,
    required List<Map<String, dynamic>> items,
    required String deliveryAddress,
    required int restaurantId,
    required String restaurantName,
    String? note,
    int? deliveryFee,
  }) async {
    try {
      final Map<String, dynamic> requestData = {
        'user_id': userId,
        'items': items,
        'delivery_address': deliveryAddress,
        'restaurant_id': restaurantId,
        'restaurant_name': restaurantName,
        'note': note ?? '',
        'delivery_fee': deliveryFee ?? 0,
      };
      
      final String jsonString = jsonEncode(requestData);
      
      final Uri url = Uri.parse(Constants.createOrderEndpoint);
      
      final http.Request request = http.Request('POST', url);
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonString;
      
      final http.StreamedResponse streamedResponse = await request.send();
      final String responseBody = await streamedResponse.stream.bytesToString();
      
      if (responseBody.isEmpty) {
        return {'success': false, 'message': 'Server mengembalikan response kosong'};
      }
      
      return jsonDecode(responseBody);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getOrders(int userId) async {
    try {
      final response = await http.post(
        Uri.parse(Constants.getOrdersEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId}),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateOrderStatus({
    required int orderId,
    required String status,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(Constants.updateOrderStatusEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'order_id': orderId,
          'status': status,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<List<dynamic>> getVegetables() async {
    try {
      final response = await http.get(
        Uri.parse(Constants.getVegetablesEndpoint),
      );
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return data['vegetables'];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<int, Set<String>>> getMenuVegetables() async {
    try {
      final response = await http.get(
        Uri.parse(Constants.getMenuVegetablesEndpoint),
      );
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        final Map<int, Set<String>> result = {};
        final List<dynamic> items = data['data'];
        for (var item in items) {
          int restaurantId = item['restaurant_id'] as int;
          String vegetable = item['vegetable_name'];
          if (!result.containsKey(restaurantId)) {
            result[restaurantId] = {};
          }
          result[restaurantId]!.add(vegetable);
        }
        return result;
      }
      return {};
    } catch (e) {
      return {};
    }
  }
}