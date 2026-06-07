import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../services/api_service.dart';
import 'menus_screen.dart';

class RestaurantsScreen extends StatefulWidget {
  const RestaurantsScreen({super.key});

  @override
  State<RestaurantsScreen> createState() => _RestaurantsScreenState();
}

class _RestaurantsScreenState extends State<RestaurantsScreen> {
  List<dynamic> _allRestaurants = [];
  List<dynamic> _filteredRestaurants = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  
  String _selectedFoodType = 'Semua';
  final List<String> _foodTypes = ['Semua', 'Ayam', 'Sapi', 'Kambing', 'Seafood', 'Babi', 'Netral'];
  
  bool _showHatedVegetableFilter = false;
  List<Map<String, dynamic>> _vegetables = [];
  Map<int, String> _vegetableNameMap = {};
  Set<int> _selectedHatedVegetables = {};
  
  Map<int, Set<String>> _restaurantVegetables = {};
  String _currentLocation = '';
  final TextEditingController _locationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadLocation();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    
    final restaurants = await ApiService.getRestaurants();
    final vegetables = await ApiService.getVegetables();
    final restaurantVegetables = await ApiService.getMenuVegetables();
    
    _vegetableNameMap.clear();
    for (var veg in vegetables) {
      int id = veg['id'] is int ? veg['id'] : int.tryParse(veg['id'].toString()) ?? 0;
      _vegetableNameMap[id] = veg['name'];
    }
    
    setState(() {
      _allRestaurants = restaurants;
      _filteredRestaurants = restaurants;
      _vegetables = List<Map<String, dynamic>>.from(vegetables);
      _restaurantVegetables = restaurantVegetables;
      _isLoading = false;
    });
    
    print('Loaded restaurants: ${restaurants.length}');
    print('Vegetable map: $_vegetableNameMap');
    print('Restaurant vegetables: $_restaurantVegetables');
  }

  Future<void> _loadLocation() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentLocation = prefs.getString('user_location') ?? 'Pilih lokasi';
    });
  }

  Future<void> _saveLocation(String location) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_location', location);
    setState(() {
      _currentLocation = location;
    });
  }

  void _showLocationDialog() {
    _locationController.text = _currentLocation == 'Pilih lokasi' ? '' : _currentLocation;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah Lokasi'),
        content: TextField(
          controller: _locationController,
          decoration: const InputDecoration(
            hintText: 'Masukkan alamat Anda',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              if (_locationController.text.isNotEmpty) {
                _saveLocation(_locationController.text);
              }
              Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _applyFilters() {
    print('Selected vegetables: $_selectedHatedVegetables');
    
    for (int vegId in _selectedHatedVegetables) {
      String vegName = _vegetableNameMap[vegId] ?? '';
      print('  Hated veg: $vegName (id=$vegId)');
    }
    
    setState(() {
      _filteredRestaurants = _allRestaurants.where((restaurant) {
        int restaurantId = restaurant['id'];
        String restoName = restaurant['name'];
        
        if (_selectedHatedVegetables.isNotEmpty) {
          Set<String> vegInResto = _restaurantVegetables[restaurantId] ?? {};
          
          for (int vegId in _selectedHatedVegetables) {
            String vegName = _vegetableNameMap[vegId] ?? '';
            if (vegInResto.contains(vegName)) {
              print('$restoName HILANG karena mengandung $vegName');
              return false;
            }
          }
        }
        
        final matchesSearch = _searchController.text.isEmpty ||
            restaurant['name'].toLowerCase().contains(_searchController.text.toLowerCase());
        
        bool matchesFoodType = _selectedFoodType == 'Semua';
        if (!matchesFoodType && restaurant['food_types'] != null) {
          matchesFoodType = restaurant['food_types'].contains(_selectedFoodType);
        }
        
        return matchesSearch && matchesFoodType;
      }).toList();
    });
    
    print('Filtered count: ${_filteredRestaurants.length}');
  }

  void _filterRestaurants(String query) {
    _applyFilters();
  }

  void _filterByFoodType(String foodType) {
    setState(() {
      _selectedFoodType = foodType;
      _applyFilters();
    });
  }

  void _applyHatedVegetableFilter() {
    _applyFilters();
    setState(() {
      _showHatedVegetableFilter = false;
    });
  }

  void _toggleHatedVegetable(int id) {
    setState(() {
      if (_selectedHatedVegetables.contains(id)) {
        _selectedHatedVegetables.remove(id);
      } else {
        _selectedHatedVegetables.add(id);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _showLogoutDialog(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari aplikasi'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              authProvider.logout(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final cartProvider = Provider.of<CartProvider>(context);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('NOGREEN'),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                onPressed: () {
                  Navigator.pushNamed(context, '/cart');
                },
              ),
              if (cartProvider.itemCount > 0)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.yellow.shade700,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '${cartProvider.itemCount}',
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.filter_alt),
            onPressed: () {
              setState(() {
                _showHatedVegetableFilter = !_showHatedVegetableFilter;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () {
              Navigator.pushNamed(context, '/profile');
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              _showLogoutDialog(context, authProvider);
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.red.shade700,
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(24),
                      bottomRight: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: _showLocationDialog,
                        child: Row(
                          children: [
                            Icon(Icons.location_on, color: Colors.white70, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _currentLocation,
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Text(
                              'Ubah',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.search, color: Colors.grey.shade600),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: 'Cari restoran...',
                                  border: InputBorder.none,
                                  hintStyle: TextStyle(color: Colors.grey.shade400),
                                ),
                                onChanged: _filterRestaurants,
                              ),
                            ),
                            if (_searchController.text.isNotEmpty)
                              IconButton(
                                icon: Icon(Icons.clear, color: Colors.grey.shade600),
                                onPressed: () {
                                  _searchController.clear();
                                  _filterRestaurants('');
                                },
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (_showHatedVegetableFilter)
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.white,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Sayur yang Dibenci',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            TextButton(
                              onPressed: _applyHatedVegetableFilter,
                              child: const Text('Terapkan'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 120,
                          child: SingleChildScrollView(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _vegetables.map((veg) {
                                int vegId = veg['id'] is int ? veg['id'] : int.tryParse(veg['id'].toString()) ?? 0;
                                bool isSelected = _selectedHatedVegetables.contains(vegId);
                                return FilterChip(
                                  label: Text(veg['name']),
                                  selected: isSelected,
                                  onSelected: (_) => _toggleHatedVegetable(vegId),
                                  backgroundColor: Colors.grey.shade200,
                                  selectedColor: Colors.red.shade100,
                                  checkmarkColor: Colors.red.shade700,
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: _foodTypes.map((foodType) {
                      bool isSelected = _selectedFoodType == foodType;
                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: FilterChip(
                          label: Text(foodType),
                          selected: isSelected,
                          onSelected: (_) => _filterByFoodType(foodType),
                          backgroundColor: Colors.grey.shade200,
                          selectedColor: Colors.red.shade100,
                          checkmarkColor: Colors.red.shade700,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _filteredRestaurants.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search_off, size: 64, color: Colors.grey.shade400),
                              const SizedBox(height: 16),
                              Text(
                                'Tidak ada restoran yang sesuai',
                                style: TextStyle(color: Colors.grey.shade500),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Coba ubah filter jenis makanan atau sayur yang dibenci',
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadAllData,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _filteredRestaurants.length,
                            itemBuilder: (context, index) {
                              final restaurant = _filteredRestaurants[index];
                              return _buildRestaurantCard(restaurant);
                            },
                          ),
                        ),
                ),
              ],
            ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.red.shade700,
        unselectedItemColor: Colors.grey,
        currentIndex: 0,
        onTap: (index) {
          if (index == 1) {
            Navigator.pushNamed(context, '/orders');
          } else if (index == 2) {
            Navigator.pushNamed(context, '/profile');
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

  Widget _buildRestaurantCard(Map<String, dynamic> restaurant) {
    double rating = restaurant['rating'] is double 
        ? restaurant['rating'] 
        : double.tryParse(restaurant['rating'].toString()) ?? 0.0;
    
    String foodTypes = restaurant['food_types'] ?? 'Netral';
    List<String> foodTypeList = foodTypes.split(', ');
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MenusScreen(restaurant: restaurant),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: Colors.red.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.restaurant, size: 35, color: Colors.red),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (restaurant['badge'] != null && restaurant['badge'].toString().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.red.shade100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              restaurant['badge'],
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.red.shade700,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        const SizedBox(width: 8),
                        Row(
                          children: [
                            const Icon(Icons.star, size: 14, color: Colors.amber),
                            const SizedBox(width: 2),
                            Text(
                              rating.toString(),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      restaurant['name'],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: foodTypeList.map((foodType) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            foodType.trim(),
                            style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.access_time, size: 12, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          restaurant['delivery_time'] ?? '15-25 min',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                        ),
                        const SizedBox(width: 12),
                        const Icon(Icons.location_on, size: 12, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          restaurant['distance'] ?? '1.2 km',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }
}