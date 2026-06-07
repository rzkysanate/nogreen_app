import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../services/api_service.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _orders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => _isLoading = true);
    
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId != null) {
      final response = await ApiService.getOrders(userId);
      if (response['success'] == true) {
        setState(() {
          _orders = response['orders'];
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } else {
      setState(() => _isLoading = false);
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'received': return 'Diterima';
      case 'prepared': return 'Dimasak';
      case 'on_the_way': return 'Dikirim';
      case 'delivered': return 'Selesai';
      default: return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'received': return Colors.orange;
      case 'prepared': return Colors.blue;
      case 'on_the_way': return Colors.purple;
      case 'delivered': return Colors.green;
      default: return Colors.grey;
    }
  }

  List<dynamic> _getFilteredOrders(String filter) {
    if (filter == 'all') return _orders;
    if (filter == 'process') {
      return _orders.where((o) => o['status'] != 'delivered').toList();
    }
    if (filter == 'completed') {
      return _orders.where((o) => o['status'] == 'delivered').toList();
    }
    return _orders;
  }

  Future<void> _orderAgain(Map<String, dynamic> order) async {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    
    cartProvider.clearCart();
    
    String restaurantName = order['restaurant_name'] ?? 'Restoran';
    int restaurantId = order['restaurant_id'] ?? 0;
    
    String itemsString = order['items'] ?? '';
    List<String> itemList = itemsString.split(', ');
    
    for (var itemName in itemList) {
      String cleanName = itemName.replaceAll(RegExp(r' \(\d+x\)'), '');
      int quantity = 1;
      RegExp quantityRegex = RegExp(r'\((\d+)x\)');
      var match = quantityRegex.firstMatch(itemName);
      if (match != null) {
        quantity = int.tryParse(match.group(1)!) ?? 1;
        cleanName = itemName.replaceAll(RegExp(r' \(\d+x\)'), '');
      }
      
      cartProvider.addItemFromOrder(
        productName: cleanName,
        restaurantName: restaurantName,
        restaurantId: restaurantId,
        price: (order['total_price'] / itemList.length).round(),
        quantity: quantity,
      );
    }
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pesanan ditambahkan ke keranjang'),
        backgroundColor: Colors.green,
      ),
    );
    
    Navigator.pushNamed(context, '/cart');
  }

  String _formatPrice(int price) {
    return price.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.');
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Riwayat Pesanan'),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                TabBar(
                  controller: _tabController,
                  labelColor: Colors.red.shade700,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: Colors.red.shade700,
                  tabs: const [
                    Tab(text: 'Semua'),
                    Tab(text: 'Dalam Proses'),
                    Tab(text: 'Selesai'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildOrderList(_getFilteredOrders('all')),
                      _buildOrderList(_getFilteredOrders('process')),
                      _buildOrderList(_getFilteredOrders('completed')),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.red.shade700,
        unselectedItemColor: Colors.grey,
        currentIndex: 1,
        onTap: (index) {
          if (index == 0) {
            Navigator.pushReplacementNamed(context, '/home');
          } else if (index == 2) {
            Navigator.pushReplacementNamed(context, '/profile');
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Orders'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildOrderList(List<dynamic> orders) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'Belum ada pesanan',
              style: TextStyle(color: Colors.grey.shade500),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacementNamed(context, '/home');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
              ),
              child: const Text('Mulai Belanja'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: orders.length,
        itemBuilder: (context, index) {
          final order = orders[index];
          String restaurantName = order['restaurant_name'] ?? 'Restoran';
          int subtotal = order['total_price'] - (order['delivery_fee'] ?? 0);
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              restaurantName,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Pesanan #${order['id']}',
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getStatusColor(order['status']).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _getStatusLabel(order['status']),
                          style: TextStyle(
                            fontSize: 10,
                            color: _getStatusColor(order['status']),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    order['items'] ?? 'Tidak ada item',
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  if (order['note'] != null && order['note'].toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Catatan: ${order['note']}',
                        style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey.shade700),
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Subtotal: Rp ${_formatPrice(subtotal)}',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                      if (order['delivery_fee'] != null && order['delivery_fee'] > 0)
                        Text(
                          'Ongkir: Rp ${_formatPrice(order['delivery_fee'])}',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    order['order_date'],
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total: Rp ${_formatPrice(order['total_price'])}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade700,
                        ),
                      ),
                      Row(
                        children: [
                          if (order['status'] != 'delivered')
                            ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => OrderTrackingScreen(
                                      orderId: order['id'],
                                      status: order['status'],
                                      restaurantName: restaurantName,
                                      deliveryAddress: order['delivery_address'] ?? '',
                                    ),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red.shade700,
                                minimumSize: const Size(80, 32),
                              ),
                              child: const Text('Lacak', style: TextStyle(fontSize: 12)),
                            ),
                          if (order['status'] == 'delivered')
                            OutlinedButton(
                              onPressed: () => _orderAgain(order),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: Colors.red.shade700),
                                minimumSize: const Size(90, 32),
                              ),
                              child: Text(
                                'Pesan Lagi',
                                style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class OrderTrackingScreen extends StatelessWidget {
  final int orderId;
  final String status;
  final String restaurantName;
  final String deliveryAddress;

  const OrderTrackingScreen({
    super.key,
    required this.orderId,
    required this.status,
    required this.restaurantName,
    required this.deliveryAddress,
  });

  int _getStatusIndex(String status) {
    switch (status) {
      case 'received': return 0;
      case 'prepared': return 1;
      case 'on_the_way': return 2;
      case 'delivered': return 3;
      default: return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentStep = _getStatusIndex(status);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lacak Pesanan'),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'ESTIMATED ARRIVAL',
                        style: TextStyle(fontSize: 12, color: Colors.red.shade700),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status == 'delivered' ? 'DELIVERED' : 'ON THE WAY',
                          style: TextStyle(fontSize: 10, color: Colors.red.shade700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        status == 'delivered' ? 'Selesai' : '10 mins',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      if (status != 'delivered')
                        const Icon(Icons.delivery_dining, color: Colors.red),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildStepper(currentStep),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.restaurant, size: 16),
                      const SizedBox(width: 8),
                      Text(restaurantName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('DELIVERY ADDRESS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    deliveryAddress.isNotEmpty ? deliveryAddress : 'Alamat tidak tersedia',
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepper(int currentStep) {
    final steps = ['Received', 'Prepared', 'On The Way', 'Delivered'];
    
    return Column(
      children: List.generate(steps.length, (index) {
        bool isCompleted = index <= currentStep;
        bool isActive = index == currentStep;
        
        return Row(
          children: [
            Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCompleted ? Colors.red.shade700 : Colors.grey.shade300,
                  ),
                  child: Center(
                    child: isCompleted
                        ? const Icon(Icons.check, size: 18, color: Colors.white)
                        : Text('${index + 1}', style: const TextStyle(color: Colors.white)),
                  ),
                ),
                if (index < steps.length - 1)
                  Container(
                    width: 2,
                    height: 40,
                    color: isCompleted ? Colors.red.shade700 : Colors.grey.shade300,
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    steps[index],
                    style: TextStyle(
                      fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                      color: isCompleted ? Colors.red.shade700 : Colors.grey.shade600,
                    ),
                  ),
                  if (isActive && currentStep != 3)
                    Text(
                      'Sedang diproses...',
                      style: TextStyle(fontSize: 12, color: Colors.red.shade700),
                    ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}