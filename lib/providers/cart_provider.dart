import 'package:flutter/material.dart';

class CartProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _items = [];
  int? _currentRestaurantId;
  String? _currentRestaurantName;
  
  BuildContext? _scaffoldContext;

  List<Map<String, dynamic>> get items => _items;
  int? get currentRestaurantId => _currentRestaurantId;
  String? get currentRestaurantName => _currentRestaurantName;

  void setContext(BuildContext context) {
    _scaffoldContext = context;
  }

  int get itemCount {
    int count = 0;
    for (var item in _items) {
      int quantity = item['quantity'] is int ? item['quantity'] : (item['quantity'] as int);
      count += quantity;
    }
    return count;
  }

  int get totalPrice {
    int total = 0;
    for (var item in _items) {
      int price = item['price'] is int ? item['price'] : int.tryParse(item['price'].toString()) ?? 0;
      int quantity = item['quantity'] is int ? item['quantity'] : int.tryParse(item['quantity'].toString()) ?? 0;
      total += price * quantity;
    }
    return total;
  }

  bool canAddFromRestaurant(int restaurantId) {
    if (_items.isEmpty) return true;
    return _currentRestaurantId == restaurantId;
  }

  void addItem(Map<String, dynamic> product) {
    int restaurantId = product['restaurant_id'] is int 
        ? product['restaurant_id'] 
        : int.tryParse(product['restaurant_id'].toString()) ?? 0;
    
    String restaurantName = product['restaurant_name'] ?? '';
    
    if (_items.isNotEmpty && _currentRestaurantId != restaurantId) {
      if (_scaffoldContext != null) {
        ScaffoldMessenger.of(_scaffoldContext!).showSnackBar(
          const SnackBar(content: Text('Tidak bisa menambahkan menu dari restoran berbeda. Keranjang hanya untuk 1 restoran.')),
        );
      }
      return;
    }
    
    _currentRestaurantId = restaurantId;
    _currentRestaurantName = restaurantName;
    
    int existingIndex = _items.indexWhere((item) => item['id'] == product['id']);
    
    if (existingIndex != -1) {
      _items[existingIndex]['quantity'] = (_items[existingIndex]['quantity'] as int) + 1;
    } else {
      _items.add({
        'id': product['id'],
        'product_name': product['product_name'],
        'restaurant_name': restaurantName,
        'restaurant_id': restaurantId,
        'price': product['price'] is int ? product['price'] : int.tryParse(product['price'].toString()) ?? 0,
        'quantity': 1,
      });
    }
    notifyListeners();
  }

  void addItemFromOrder({
    required String productName,
    required String restaurantName,
    required int restaurantId,
    required int price,
    required int quantity,
  }) {
    _currentRestaurantId = restaurantId;
    _currentRestaurantName = restaurantName;
    
    int existingIndex = _items.indexWhere((item) => item['product_name'] == productName);
    
    if (existingIndex != -1) {
      _items[existingIndex]['quantity'] = (_items[existingIndex]['quantity'] as int) + quantity;
    } else {
      _items.add({
        'id': DateTime.now().millisecondsSinceEpoch,
        'product_name': productName,
        'restaurant_name': restaurantName,
        'restaurant_id': restaurantId,
        'price': price,
        'quantity': quantity,
      });
    }
    notifyListeners();
  }

  void removeItem(int productId) {
    int existingIndex = _items.indexWhere((item) => item['id'] == productId);
    
    if (existingIndex != -1) {
      int currentQuantity = _items[existingIndex]['quantity'] as int;
      if (currentQuantity > 1) {
        _items[existingIndex]['quantity'] = currentQuantity - 1;
      } else {
        _items.removeAt(existingIndex);
      }
    }
    
    if (_items.isEmpty) {
      _currentRestaurantId = null;
      _currentRestaurantName = null;
    }
    
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    _currentRestaurantId = null;
    _currentRestaurantName = null;
    notifyListeners();
  }
}