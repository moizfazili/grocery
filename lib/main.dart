// ==================== IMPORTS ====================
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';

// ==================== CONSTANTS ====================
const String kAppName = 'TR Solutions Grocery';
const String kCurrencySymbol = '₹';
const double kMinOrderValue = 200.0;
const double kFreeDeliveryThreshold = 500.0;
const double kStandardDeliveryFee = 40.0;
const double kExpressDeliveryFee = 80.0;

const List<String> kSupportedPincodes = [
  '560001', '560002', '560038', '560100', '400001', '110001', '700001', '600001'
];

// ==================== DATA MODELS ====================
enum UserRole { customer, delivery, manager, admin }
enum OrderStatus { placed, confirmed, picking, packed, outForDelivery, delivered, cancelled }
enum DeliveryType { express, standard, scheduled }

class User {
  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
  });
}

class ProductVariant {
  final String id;
  final String weightOrQty;
  final double price;
  final double originalPrice;
  int stock;

  ProductVariant({
    required this.id,
    required this.weightOrQty,
    required this.price,
    required this.originalPrice,
    required this.stock,
  });

  double get discountPercentage =>
      originalPrice > price ? ((originalPrice - price) / originalPrice) * 100 : 0;
}

class Product {
  final String id;
  final String name;
  final String category;
  final String brand;
  final String description;
  final String imageUrl;
  final bool isVeg;
  final bool isOrganic;
  final bool isFreshToday;
  final double rating;
  final int reviewCount;
  final List<ProductVariant> variants;
  int selectedVariantIndex;

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.brand,
    required this.description,
    required this.imageUrl,
    this.isVeg = true,
    this.isOrganic = false,
    this.isFreshToday = false,
    required this.rating,
    required this.reviewCount,
    required this.variants,
    this.selectedVariantIndex = 0,
  });

  ProductVariant get currentVariant => variants[selectedVariantIndex];
}

class CartItem {
  final Product product;
  int variantIndex;
  int quantity;

  CartItem({
    required this.product,
    required this.variantIndex,
    required this.quantity,
  });

  ProductVariant get variant => product.variants[variantIndex];
  double get totalPrice => variant.price * quantity;
}

class Address {
  final String id;
  final String name;
  final String phone;
  final String flat;
  final String street;
  final String area;
  final String city;
  final String state;
  final String pincode;
  final String type; // Home, Work, Other
  bool isDefault;

  Address({
    required this.id,
    required this.name,
    required this.phone,
    required this.flat,
    required this.street,
    required this.area,
    required this.city,
    required this.state,
    required this.pincode,
    required this.type,
    this.isDefault = false,
  });

  String get fullAddress => '$flat, $street, $area, $city, $state - $pincode';
}

class Coupon {
  final String code;
  final String title;
  final String description;
  final double discountValue;
  final bool isPercentage;
  final double minOrder;
  final bool isFreeDelivery;

  Coupon({
    required this.code,
    required this.title,
    required this.description,
    required this.discountValue,
    this.isPercentage = false,
    this.minOrder = 0,
    this.isFreeDelivery = false,
  });
}

class Order {
  final String id;
  final DateTime date;
  final List<CartItem> items;
  final Address deliveryAddress;
  final DeliveryType deliveryType;
  final String deliveryTimeSlot;
  final String paymentMethod;
  final double itemTotal;
  final double deliveryFee;
  final double discount;
  final double tax;
  final double grandTotal;
  OrderStatus status;

  Order({
    required this.id,
    required this.date,
    required this.items,
    required this.deliveryAddress,
    required this.deliveryType,
    required this.deliveryTimeSlot,
    required this.paymentMethod,
    required this.itemTotal,
    required this.deliveryFee,
    required this.discount,
    required this.tax,
    required this.grandTotal,
    this.status = OrderStatus.placed,
  });
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  bool isRead;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.isRead = false,
  });
}

class Review {
  final String id;
  final String userName;
  final double rating;
  final String comment;
  final DateTime date;

  Review({
    required this.id,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.date,
  });
}

class SupportTicket {
  final String id;
  final String subject;
  final String category;
  final String description;
  final String orderId;
  String status; // Open, In Progress, Resolved

  SupportTicket({
    required this.id,
    required this.subject,
    required this.category,
    required this.description,
    this.orderId = '',
    this.status = 'Open',
  });
}

// ==================== MOCK DATABASE GENERATOR ====================
class MockDatabase {
  static List<String> categories = [
    'Fruits & Vegetables',
    'Dairy & Eggs',
    'Meat & Seafood',
    'Bakery',
    'Rice & Grains',
    'Pulses',
    'Flour & Atta',
    'Spices & Masala',
    'Cooking Oil',
    'Snacks & Munchies',
    'Biscuits & Cookies',
    'Chocolates & Sweets',
    'Beverages',
    'Tea & Coffee',
    'Frozen Food',
    'Instant Food',
    'Personal Care',
    'Cleaning Supplies',
    'Baby Care',
    'Pet Supplies',
  ];

  static List<Product> generateProducts() {
    List<Product> products = [];
    int idCounter = 1;

    final productSpecs = [
      // Fruits & Vegetables
      ('Fresh Alphonso Mangoes', 'Fruits & Vegetables', 'FarmFresh', true, true, true, 4.8, 120, [('1 kg', 299.0, 399.0, 50), ('2 kg', 560.0, 798.0, 30)]),
      ('Organic Bananas', 'Fruits & Vegetables', 'OrganicTribe', true, true, true, 4.5, 95, [('1 dozen', 60.0, 80.0, 100)]),
      ('Red Tomatoes', 'Fruits & Vegetables', 'FreshField', true, true, true, 4.3, 210, [('1 kg', 40.0, 55.0, 150), ('2 kg', 75.0, 110.0, 80)]),
      ('Hybrid Potatoes', 'Fruits & Vegetables', 'FreshField', true, false, true, 4.2, 180, [('1 kg', 32.0, 40.0, 200), ('5 kg', 150.0, 200.0, 60)]),
      ('Fresh Onions', 'Fruits & Vegetables', 'FarmFresh', true, false, true, 4.4, 340, [('1 kg', 35.0, 48.0, 300), ('3 kg', 98.0, 144.0, 100)]),
      
      // Dairy & Eggs
      ('Amul Taaza Toned Milk', 'Dairy & Eggs', 'Amul', true, false, true, 4.7, 500, [('500 ml', 27.0, 28.0, 120), ('1 L', 54.0, 56.0, 80)]),
      ('Mother Dairy Curd', 'Dairy & Eggs', 'Mother Dairy', true, false, true, 4.6, 230, [('400 g', 35.0, 40.0, 90), ('1 kg', 75.0, 85.0, 40)]),
      ('Amul Pasteurised Butter', 'Dairy & Eggs', 'Amul', true, false, false, 4.9, 650, [('100 g', 56.0, 60.0, 150), ('500 g', 275.0, 290.0, 70)]),
      ('Farm Fresh Brown Eggs', 'Dairy & Eggs', 'EggFirst', false, true, true, 4.6, 140, [('6 pcs', 65.0, 80.0, 60), ('12 pcs', 120.0, 150.0, 40)]),
      
      // Staples & Grains
      ('Fortune Chakki Fresh Atta', 'Flour & Atta', 'Fortune', true, false, false, 4.7, 410, [('5 kg', 230.0, 275.0, 80), ('10 kg', 445.0, 530.0, 40)]),
      ('India Gate Basmati Rice', 'Rice & Grains', 'India Gate', true, false, false, 4.8, 320, [('1 kg', 140.0, 180.0, 100), ('5 kg', 650.0, 850.0, 50)]),
      ('Tata Salt Vacuum Evaporated', 'Spices & Masala', 'Tata', true, false, false, 4.9, 990, [('1 kg', 28.0, 30.0, 500)]),
      ('Fortune Sunlite Sunflower Oil', 'Cooking Oil', 'Fortune', true, false, false, 4.5, 290, [('1 L', 145.0, 175.0, 120), ('5 L', 710.0, 850.0, 30)]),
      
      // Beverages & Snacks
      ('Tata Tea Gold Premium', 'Tea & Coffee', 'Tata', true, false, false, 4.8, 430, [('250 g', 160.0, 180.0, 90), ('500 g', 310.0, 360.0, 60)]),
      ('Nescafe Classic Instant Coffee', 'Tea & Coffee', 'Nescafe', true, false, false, 4.7, 510, [('100 g', 320.0, 360.0, 80)]),
      ('Lays Classic Salted Potato Chips', 'Snacks & Munchies', 'Lays', true, false, false, 4.4, 600, [('50 g', 20.0, 20.0, 200), ('115 g', 50.0, 50.0, 150)]),
      ('Coca-Cola Soft Drink', 'Beverages', 'Coca-Cola', true, false, false, 4.6, 800, [('750 ml', 40.0, 45.0, 180), ('1.25 L', 65.0, 75.0, 100)]),

      // Personal & Home
      ('Dettol Original Bathing Soap', 'Personal Care', 'Dettol', true, false, false, 4.7, 340, [('125 g (Pack of 3)', 140.0, 165.0, 90)]),
      ('Surf Excel Easy Wash Detergent', 'Cleaning Supplies', 'Surf Excel', true, false, false, 4.8, 420, [('1 kg', 135.0, 155.0, 110), ('3 kg', 380.0, 440.0, 40)]),
      ('Pampers Baby Dry Diapers', 'Baby Care', 'Pampers', true, false, false, 4.6, 190, [('M Size (30 pcs)', 499.0, 699.0, 45)])
    ];

    for (var spec in productSpecs) {
      products.add(
        Product(
          id: 'P${idCounter.toString().padLeft(3, '0')}',
          name: spec.$1,
          category: spec.$2,
          brand: spec.$3,
          description: 'High quality fresh ${spec.$1} directly delivered by TR Solutions. Packaged under hygienic conditions to ensure prime quality.',
          imageUrl: 'https://picsum.photos/seed/${idCounter + 50}/300/300',
          isVeg: spec.$4,
          isOrganic: spec.$5,
          isFreshToday: spec.$6,
          rating: spec.$7,
          reviewCount: spec.$8,
          variants: spec.$9.map((v) => ProductVariant(
            id: 'V_${idCounter}_${v.$1}',
            weightOrQty: v.$1,
            price: v.$2,
            originalPrice: v.$3,
            stock: v.$4,
          )).toList(),
        ),
      );
      idCounter++;
    }

    // Generate remaining dummy catalog items up to 100 items dynamically
    for (int i = idCounter; i <= 100; i++) {
      String cat = categories[i % categories.length];
      products.add(
        Product(
          id: 'P${i.toString().padLeft(3, '0')}',
          name: 'TR Choice $cat Item #$i',
          category: cat,
          brand: 'TR Choice',
          description: 'Premium quality grocery essential provided by TR Solutions network suppliers.',
          imageUrl: 'https://picsum.photos/seed/$i/300/300',
          isVeg: true,
          isOrganic: i % 3 == 0,
          isFreshToday: i % 2 == 0,
          rating: 4.0 + (i % 10) / 10.0,
          reviewCount: 20 + i * 2,
          variants: [
            ProductVariant(
              id: 'V_${i}_1',
              weightOrQty: '${(i % 5) + 1} unit/kg',
              price: (50 + (i * 7) % 400).toDouble(),
              originalPrice: (65 + (i * 7) % 400).toDouble(),
              stock: i % 4 == 0 ? 3 : 25, // Some low stock for testing
            )
          ],
        ),
      );
    }

    return products;
  }
}

// ==================== STATE MANAGEMENT ====================
class AppState extends ChangeNotifier {
  // Auth state
  User currentUser = User(
    id: 'U001',
    name: 'Abdul Customer',
    email: 'customer@trsolutions.com',
    phone: '+91 9876543210',
    role: UserRole.customer,
  );
  bool isLoggedIn = true;

  // Catalog & Inventory
  List<Product> products = MockDatabase.generateProducts();
  List<String> categories = MockDatabase.categories;

  // Shopping Cart & Wishlist
  List<CartItem> cart = [];
  Set<String> wishlistProductIds = {};

  // Location & Address
  String selectedPincode = '560001';
  String selectedCity = 'Bengaluru';
  bool isDeliveryAvailable = true;
  List<Address> addresses = [
    Address(
      id: 'A1',
      name: 'Abdul Customer',
      phone: '+91 9876543210',
      flat: 'Flat 402, Green Towers',
      street: '10th Main Road, Indiranagar',
      area: 'Indiranagar',
      city: 'Bengaluru',
      state: 'Karnataka',
      pincode: '560038',
      type: 'Home',
      isDefault: true,
    ),
  ];
  int selectedAddressIndex = 0;

  // Delivery & Checkout state
  DeliveryType selectedDeliveryType = DeliveryType.standard;
  String selectedTimeSlot = 'Today, 4:00 PM - 6:00 PM';
  Coupon? appliedCoupon;

  // Orders & Notifications
  List<Order> orders = [];
  List<AppNotification> notifications = [
    AppNotification(
      id: 'N1',
      title: 'Welcome to TR Solutions!',
      body: 'Get ₹100 off on your first order with coupon code TRFIRST.',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
    ),
  ];
  List<SupportTicket> supportTickets = [];

  // App Theme
  bool isDarkMode = false;

  // Flash Sale Timer
  int flashSaleSecondsRemaining = 7200; // 2 hours
  Timer? _timer;

  AppState() {
    _startFlashSaleTimer();
  }

  void _startFlashSaleTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (flashSaleSecondsRemaining > 0) {
        flashSaleSecondsRemaining--;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // --- Theme ---
  void toggleTheme() {
    isDarkMode = !isDarkMode;
    notifyListeners();
  }

  // --- Auth Switcher ---
  void switchRole(UserRole role) {
    switch (role) {
      case UserRole.customer:
        currentUser = User(id: 'U1', name: 'Demo Customer', email: 'customer@trsolutions.com', phone: '9876543210', role: UserRole.customer);
        break;
      case UserRole.delivery:
        currentUser = User(id: 'U2', name: 'Ramesh Delivery', email: 'delivery@trsolutions.com', phone: '9876543211', role: UserRole.delivery);
        break;
      case UserRole.manager:
        currentUser = User(id: 'U3', name: 'Suresh Manager', email: 'manager@trsolutions.com', phone: '9876543212', role: UserRole.manager);
        break;
      case UserRole.admin:
        currentUser = User(id: 'U4', name: 'Admin TR', email: 'admin@trsolutions.com', phone: '9876543213', role: UserRole.admin);
        break;
    }
    isLoggedIn = true;
    notifyListeners();
  }

  // --- Location & Pincode ---
  void updatePincode(String pincode) {
    selectedPincode = pincode;
    isDeliveryAvailable = kSupportedPincodes.contains(pincode);
    notifyListeners();
  }

  // --- Wishlist ---
  void toggleWishlist(String productId) {
    if (wishlistProductIds.contains(productId)) {
      wishlistProductIds.remove(productId);
    } else {
      wishlistProductIds.add(productId);
    }
    notifyListeners();
  }

  // --- Cart Calculations ---
  double get cartItemTotal => cart.fold(0, (sum, item) => sum + item.totalPrice);
  
  double get cartDeliveryFee {
    if (cart.isEmpty) return 0;
    if (cartItemTotal >= kFreeDeliveryThreshold || (appliedCoupon?.isFreeDelivery ?? false)) {
      return 0.0;
    }
    return selectedDeliveryType == DeliveryType.express ? kExpressDeliveryFee : kStandardDeliveryFee;
  }

  double get cartDiscount {
    if (appliedCoupon == null) return 0.0;
    if (appliedCoupon!.isFreeDelivery) return 0.0;
    if (cartItemTotal < appliedCoupon!.minOrder) return 0.0;

    if (appliedCoupon!.isPercentage) {
      return (cartItemTotal * appliedCoupon!.discountValue) / 100.0;
    } else {
      return appliedCoupon!.discountValue;
    }
  }

  double get cartTax => (cartItemTotal - cartDiscount) * 0.05; // 5% GST

  double get cartGrandTotal => max(0, cartItemTotal + cartDeliveryFee + cartTax - cartDiscount);

  // --- Cart Actions ---
  String? addToCart(Product product, {int variantIndex = 0, int quantity = 1}) {
    final variant = product.variants[variantIndex];
    
    // Check stock
    final existingIndex = cart.indexWhere(
        (item) => item.product.id == product.id && item.variantIndex == variantIndex);
    int currentQtyInCart = existingIndex != -1 ? cart[existingIndex].quantity : 0;

    if (currentQtyInCart + quantity > variant.stock) {
      return 'Cannot add more. Only ${variant.stock} units available in stock.';
    }

    if (existingIndex != -1) {
      cart[existingIndex].quantity += quantity;
    } else {
      cart.add(CartItem(product: product, variantIndex: variantIndex, quantity: quantity));
    }
    notifyListeners();
    return null;
  }

  void updateCartQuantity(CartItem item, int delta) {
    final newQty = item.quantity + delta;
    if (newQty <= 0) {
      cart.remove(item);
    } else if (newQty <= item.variant.stock) {
      item.quantity = newQty;
    }
    notifyListeners();
  }

  void removeFromCart(CartItem item) {
    cart.remove(item);
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    appliedCoupon = null;
    notifyListeners();
  }

  // --- Coupons ---
  String? applyCoupon(String code) {
    final cleanCode = code.trim().toUpperCase();
    Coupon? coupon;

    if (cleanCode == 'TRGROCERY20') {
      coupon = Coupon(code: 'TRGROCERY20', title: '20% OFF', description: '20% off on all items', discountValue: 20, isPercentage: true, minOrder: 300);
    } else if (cleanCode == 'TR500') {
      coupon = Coupon(code: 'TR500', title: '₹500 OFF', description: 'Flat ₹500 off on large orders', discountValue: 500, minOrder: 2000);
    } else if (cleanCode == 'TRFREE') {
      coupon = Coupon(code: 'TRFREE', title: 'Free Delivery', description: 'Free delivery on your cart', discountValue: 0, isFreeDelivery: true);
    } else if (cleanCode == 'TRFIRST') {
      coupon = Coupon(code: 'TRFIRST', title: '₹100 OFF', description: 'Flat ₹100 off for first order', discountValue: 100, minOrder: 400);
    }

    if (coupon == null) {
      return 'Invalid coupon code.';
    }

    if (cartItemTotal < coupon.minOrder) {
      return 'Minimum order value for this coupon is ₹${coupon.minOrder.toInt()}.';
    }

    appliedCoupon = coupon;
    notifyListeners();
    return null;
  }

  void removeCoupon() {
    appliedCoupon = null;
    notifyListeners();
  }

  // --- Orders ---
  Order placeOrder(String paymentMethod) {
    final newOrder = Order(
      id: 'TR-${Random().nextInt(899999) + 100000}',
      date: DateTime.now(),
      items: List.from(cart),
      deliveryAddress: addresses[selectedAddressIndex],
      deliveryType: selectedDeliveryType,
      deliveryTimeSlot: selectedTimeSlot,
      paymentMethod: paymentMethod,
      itemTotal: cartItemTotal,
      deliveryFee: cartDeliveryFee,
      discount: cartDiscount,
      tax: cartTax,
      grandTotal: cartGrandTotal,
      status: OrderStatus.placed,
    );

    // Reduce inventory stock
    for (var item in cart) {
      item.variant.stock = max(0, item.variant.stock - item.quantity);
    }

    orders.insert(0, newOrder);
    clearCart();

    // Push notification
    notifications.insert(
      0,
      AppNotification(
        id: 'N_${newOrder.id}',
        title: 'Order Placed successfully!',
        body: 'Your TR Solutions Order #${newOrder.id} of ₹${newOrder.grandTotal.toStringAsFixed(0)} has been placed.',
        timestamp: DateTime.now(),
      ),
    );

    notifyListeners();
    return newOrder;
  }

  void updateOrderStatus(String orderId, OrderStatus status) {
    final index = orders.indexWhere((o) => o.id == orderId);
    if (index != -1) {
      orders[index].status = status;
      notifyListeners();
    }
  }

  void cancelOrder(String orderId) {
    updateOrderStatus(orderId, OrderStatus.cancelled);
  }

  void reorder(Order order) {
    for (var item in order.items) {
      addToCart(item.product, variantIndex: item.variantIndex, quantity: item.quantity);
    }
  }

  // --- Address Management ---
  void addAddress(Address addr) {
    addresses.add(addr);
    notifyListeners();
  }

  // --- Support Tickets ---
  void createTicket(String subject, String category, String description, String orderId) {
    supportTickets.add(SupportTicket(
      id: 'TICK-${Random().nextInt(899) + 100}',
      subject: subject,
      category: category,
      description: description,
      orderId: orderId,
    ));
    notifyListeners();
  }
}

// InheritedNotifier Provider for easy access across single file
class AppStateProvider extends InheritedNotifier<AppState> {
  const AppStateProvider({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppStateProvider>()!.notifier!;
  }
}

// ==================== THEME DEFINITION ====================
class AppTheme {
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF00A86B), // Fresh TR Green
      primary: const Color(0xFF00A86B),
      secondary: const Color(0xFF0288D1),
      surface: const Color(0xFFF8F9FA),
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: const Color(0xFFF4F6F8),
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: Colors.black87),
      titleTextStyle: TextStyle(color: Colors.black87, fontSize: 18, fontWeight: FontWeight.bold),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF00A86B),
      primary: const Color(0xFF00C853),
      secondary: const Color(0xFF29B6F6),
      surface: const Color(0xFF121212),
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: const Color(0xFF0A0A0A),
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: const Color(0xFF1E1E1E),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1E1E1E),
      elevation: 0,
      iconTheme: IconThemeData(color: Colors.white),
      titleTextStyle: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
    ),
  );
}

// ==================== REUSABLE WIDGETS ====================
class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  const ProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);
    final variant = product.currentVariant;
    final isWishlisted = state.wishlistProductIds.contains(product.id);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Stack
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Image.network(
                    product.imageUrl,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 120,
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.shopping_basket, size: 40, color: Colors.grey),
                    ),
                  ),
                ),
                if (variant.discountPercentage > 0)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red.shade600,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${variant.discountPercentage.toInt()}% OFF',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: IconButton(
                    icon: Icon(
                      isWishlisted ? Icons.favorite : Icons.favorite_border,
                      color: isWishlisted ? Colors.red : Colors.grey.shade700,
                      size: 20,
                    ),
                    onPressed: () => state.toggleWishlist(product.id),
                  ),
                ),
                if (product.isFreshToday)
                  Positioned(
                    bottom: 4,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.shade800,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Fresh Today',
                        style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
              ],
            ),
            // Text Details
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.brand,
                      style: TextStyle(fontSize: 10, color: Colors.grey.shade600, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    Text(
                      variant.weightOrQty,
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$kCurrencySymbol${variant.price.toStringAsFixed(0)}',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF00A86B)),
                            ),
                            if (variant.originalPrice > variant.price)
                              Text(
                                '$kCurrencySymbol${variant.originalPrice.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  decoration: TextDecoration.lineThrough,
                                  color: Colors.grey,
                                ),
                              ),
                          ],
                        ),
                        InkWell(
                          onTap: () {
                            final err = state.addToCart(product);
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(err ?? '${product.name} added to cart!'),
                                duration: const Duration(seconds: 1),
                                backgroundColor: err == null ? const Color(0xFF00A86B) : Colors.red,
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00A86B).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF00A86B)),
                            ),
                            child: const Text(
                              'ADD',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00A86B),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAll;

  const SectionHeader({super.key, required this.title, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              child: const Text('See All', style: TextStyle(color: Color(0xFF00A86B), fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }
}

// ==================== MAIN ROUTER & APP ENTRY ====================
void main() {
  runApp(const TRSolutionsApp());
}

class TRSolutionsApp extends StatefulWidget {
  const TRSolutionsApp({super.key});

  @override
  State<TRSolutionsApp> createState() => _TRSolutionsAppState();
}

class _TRSolutionsAppState extends State<TRSolutionsApp> {
  late AppState _appState;

  @override
  void initState() {
    super.initState() ;
    _appState = AppState();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateProvider(
      state: _appState,
      child: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) {
          return MaterialApp(
            title: kAppName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: _appState.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            home: const RoleBasedShell(),
          );
        },
      ),
    );
  }
}

class RoleBasedShell extends StatelessWidget {
  const RoleBasedShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);

    if (!state.isLoggedIn) {
      return const LoginScreen();
    }

    switch (state.currentUser.role) {
      case UserRole.customer:
        return const CustomerMainNavigation();
      case UserRole.delivery:
        return const DeliveryDashboardScreen();
      case UserRole.manager:
        return const StoreManagerDashboardScreen();
      case UserRole.admin:
        return const AdminDashboardScreen();
    }
  }
}

// ==================== CUSTOMER NAVIGATION ====================
class CustomerMainNavigation extends StatefulWidget {
  const CustomerMainNavigation({super.key});

  @override
  State<CustomerMainNavigation> createState() => _CustomerMainNavigationState();
}

class _CustomerMainNavigationState extends State<CustomerMainNavigation> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    CategoriesScreen(),
    CartScreen(),
    OrdersScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);
    final cartCount = state.cart.fold(0, (sum, i) => sum + i.quantity);

    return Scaffold(
      body: SafeArea(child: _screens[_currentIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          const NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'Categories'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_cart),
            ),
            label: 'Cart',
          ),
          const NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Orders'),
          const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

// ==================== HOME SCREEN ====================
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Theme.of(context).cardColor,
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on, color: Color(0xFF00A86B)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '${state.selectedCity} ${state.selectedPincode}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const Icon(Icons.keyboard_arrow_down, size: 18),
                            ],
                          ),
                          Text(
                            state.isDeliveryAvailable ? 'Delivering in 15-30 mins' : 'Delivery unavailable here',
                            style: TextStyle(
                              fontSize: 11,
                              color: state.isDeliveryAvailable ? Colors.grey.shade600 : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.notifications_none),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                    ),
                    IconButton(
                      icon: const Icon(Icons.favorite_border),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WishlistScreen())),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Search Trigger
                InkWell(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen())),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search, color: Colors.grey.shade600),
                        const SizedBox(width: 8),
                        Text(
                          'Search groceries, fruits, vegetables...',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Role Quick Switcher Demo Banner
          Container(
            color: Colors.amber.shade100,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                const Icon(Icons.alt_route, size: 16, color: Colors.black87),
                const SizedBox(width: 6),
                const Text('Demo Role Switch: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87)),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: UserRole.values.map((role) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: ChoiceChip(
                            label: Text(role.name.toUpperCase(), style: const TextStyle(fontSize: 9)),
                            selected: state.currentUser.role == role,
                            onSelected: (_) => state.switchRole(role),
                            visualDensity: VisualDensity.compact,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Main Promotion Banner
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              height: 140,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF00A86B), Color(0xFF00796B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.yellow.shade700,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text('TR SOLUTIONS SPECIAL', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.black)),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Fresh Groceries\nin 15 Minutes!',
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          const Text('Free delivery on orders above ₹500', style: TextStyle(color: Colors.white70, fontSize: 11)),
                        ],
                      ),
                    ),
                    const Icon(Icons.local_shipping, size: 70, color: Colors.white24),
                  ],
                ),
              ),
            ),
          ),

          // Flash Sale Countdown Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.bolt, color: Colors.red, size: 28),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('FLASH SALE - UP TO 50% OFF', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 13)),
                        Text('Ends in: ${_formatSeconds(state.flashSaleSecondsRemaining)}', style: TextStyle(fontSize: 12, color: Colors.red.shade900)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('View All'),
                  ),
                ],
              ),
            ),
          ),

          // Categories Horizontal Grid
          const SectionHeader(title: 'Shop by Category'),
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: state.categories.length,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemBuilder: (context, idx) {
                final cat = state.categories[idx];
                return InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => CategoryProductsScreen(category: cat)),
                    );
                  },
                  child: Container(
                    width: 75,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: const Color(0xFF00A86B).withOpacity(0.1),
                          child: Icon(_getCategoryIcon(cat), color: const Color(0xFF00A86B)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          cat,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Fresh Today Section
          const SectionHeader(title: 'Fresh Today 🍎'),
          SizedBox(
            height: 230,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: state.products.where((p) => p.isFreshToday).length,
              itemBuilder: (context, idx) {
                final prod = state.products.where((p) => p.isFreshToday).toList()[idx];
                return Container(
                  width: 150,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  child: ProductCard(
                    product: prod,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: prod))),
                  ),
                );
              },
            ),
          ),

          // Best Sellers Section
          const SectionHeader(title: 'Best Sellers ⭐'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 6,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.7,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemBuilder: (context, idx) {
                final prod = state.products[idx];
                return ProductCard(
                  product: prod,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: prod))),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  static String _formatSeconds(int sec) {
    final h = (sec / 3600).floor().toString().padLeft(2, '0');
    final m = ((sec % 3600) / 60).floor().toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  static IconData _getCategoryIcon(String cat) {
    if (cat.contains('Fruit') || cat.contains('Vegetable')) return Icons.eco;
    if (cat.contains('Dairy')) return Icons.egg_alt;
    if (cat.contains('Meat')) return Icons.set_meal;
    if (cat.contains('Bakery')) return Icons.bakery_dining;
    if (cat.contains('Rice') || cat.contains('Grains')) return Icons.grain;
    if (cat.contains('Beverage')) return Icons.local_drink;
    if (cat.contains('Snacks')) return Icons.fastfood;
    return Icons.shopping_bag;
  }
}

// ==================== CATEGORIES SCREEN ====================
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: state.categories.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 1.3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemBuilder: (context, idx) {
          final cat = state.categories[idx];
          final itemCount = state.products.where((p) => p.category == cat).length;
          return InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryProductsScreen(category: cat))),
            borderRadius: BorderRadius.circular(16),
            child: Card(
              color: Theme.of(context).cardColor,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(HomeScreen._getCategoryIcon(cat), size: 36, color: const Color(0xFF00A86B)),
                    const SizedBox(height: 8),
                    Text(cat, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 2),
                    Text('$itemCount Products', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class CategoryProductsScreen extends StatelessWidget {
  final String category;
  const CategoryProductsScreen({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);
    final prods = state.products.where((p) => p.category == category).toList();

    return Scaffold(
      appBar: AppBar(title: Text(category)),
      body: prods.isEmpty
          ? const Center(child: Text('No products available in this category.'))
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: prods.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.7,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemBuilder: (context, idx) {
                return ProductCard(
                  product: prods[idx],
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: prods[idx]))),
                );
              },
            ),
    );
  }
}

// ==================== PRODUCT DETAILS SCREEN ====================
class ProductDetailsScreen extends StatefulWidget {
  final Product product;
  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int _selectedVariantIndex = 0;

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);
    final variant = widget.product.variants[_selectedVariantIndex];
    final isWishlisted = state.wishlistProductIds.contains(widget.product.id);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: Icon(isWishlisted ? Icons.favorite : Icons.favorite_border, color: isWishlisted ? Colors.red : null),
            onPressed: () => state.toggleWishlist(widget.product.id),
          ),
          IconButton(icon: const Icon(Icons.share), onPressed: () {}),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Box
            Container(
              height: 240,
              width: double.infinity,
              color: Colors.white,
              child: Image.network(widget.product.imageUrl, fit: BoxFit.contain),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(widget.product.brand, style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
                      Row(
                        children: [
                          const Icon(Icons.star, size: 16, color: Colors.amber),
                          Text(' ${widget.product.rating} (${widget.product.reviewCount} reviews)', style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(widget.product.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),

                  // Variant Picker
                  const Text('Select Pack Size:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: List.generate(widget.product.variants.length, (idx) {
                      final v = widget.product.variants[idx];
                      final isSelected = _selectedVariantIndex == idx;
                      return ChoiceChip(
                        label: Text('${v.weightOrQty} - $kCurrencySymbol${v.price.toInt()}'),
                        selected: isSelected,
                        onSelected: (_) => setState(() => _selectedVariantIndex = idx),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),

                  // Pricing & Stock
                  Row(
                    children: [
                      Text(
                        '$kCurrencySymbol${variant.price.toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF00A86B)),
                      ),
                      const SizedBox(width: 8),
                      if (variant.originalPrice > variant.price) ...[
                        Text(
                          '$kCurrencySymbol${variant.originalPrice.toStringAsFixed(0)}',
                          style: const TextStyle(fontSize: 14, decoration: TextDecoration.lineThrough, color: Colors.grey),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(4)),
                          child: Text('${variant.discountPercentage.toInt()}% OFF', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    variant.stock > 0 ? (variant.stock < 5 ? 'Only ${variant.stock} left in stock!' : 'In Stock') : 'Out of Stock',
                    style: TextStyle(color: variant.stock > 0 ? (variant.stock < 5 ? Colors.orange : Colors.green) : Colors.red, fontWeight: FontWeight.bold),
                  ),

                  const Divider(height: 32),
                  const Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 6),
                  Text(widget.product.description, style: TextStyle(color: Colors.grey.shade700, height: 1.4)),

                  const SizedBox(height: 16),
                  const Text('Freshness & Quality Guarantee', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 6),
                  const Text('Sourced directly from verified TR Solutions suppliers. Delivered in temperature-controlled packaging.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: variant.stock == 0 ? null : () {
                  final err = state.addToCart(widget.product, variantIndex: _selectedVariantIndex);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err ?? 'Added to Cart'), backgroundColor: err == null ? const Color(0xFF00A86B) : Colors.red),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00A86B),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('ADD TO CART', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== SEARCH SCREEN ====================
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';
  String? _selectedCategory;
  bool _vegOnly = false;

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);
    final results = state.products.where((p) {
      final matchesQuery = p.name.toLowerCase().contains(_query.toLowerCase()) || p.brand.toLowerCase().contains(_query.toLowerCase());
      final matchesCat = _selectedCategory == null || p.category == _selectedCategory;
      final matchesVeg = !_vegOnly || p.isVeg;
      return matchesQuery && matchesCat && matchesVeg;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Search products, brands...', border: InputBorder.none),
          onChanged: (val) => setState(() => _query = val),
        ),
      ),
      body: Column(
        children: [
          // Filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Vegetarian Only'),
                  selected: _vegOnly,
                  onSelected: (val) => setState(() => _vegOnly = val),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  hint: const Text('Category'),
                  value: _selectedCategory,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Categories')),
                    ...state.categories.map((c) => DropdownMenuItem(value: c, child: Text(c))),
                  ],
                  onChanged: (val) => setState(() => _selectedCategory = val),
                ),
              ],
            ),
          ),

          // Product Results
          Expanded(
            child: results.isEmpty
                ? const Center(child: Text('No matching products found.'))
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: results.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.7,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemBuilder: (context, idx) {
                      return ProductCard(
                        product: results[idx],
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: results[idx]))),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ==================== WISHLIST SCREEN ====================
class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);
    final wishlistedProducts = state.products.where((p) => state.wishlistProductIds.contains(p.id)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('My Wishlist')),
      body: wishlistedProducts.isEmpty
          ? const Center(child: Text('Your wishlist is empty.'))
          : ListView.builder(
              itemCount: wishlistedProducts.length,
              itemBuilder: (context, idx) {
                final prod = wishlistedProducts[idx];
                return ListTile(
                  leading: Image.network(prod.imageUrl, width: 50, height: 50, fit: BoxFit.cover),
                  title: Text(prod.name),
                  subtitle: Text('$kCurrencySymbol${prod.currentVariant.price.toInt()}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.shopping_cart_outlined, color: Color(0xFF00A86B)),
                    onPressed: () {
                      state.addToCart(prod);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Moved to Cart')));
                    },
                  ),
                );
              },
            ),
    );
  }
}

// ==================== CART SCREEN ====================
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);
    final couponController = TextEditingController();

    if (state.cart.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('Your Cart is Empty', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Explore categories to add items', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping Cart'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => state.clearCart(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cart Items List
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: state.cart.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, idx) {
                final item = state.cart[idx];
                return Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(item.product.imageUrl, width: 60, height: 60, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text(item.variant.weightOrQty, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                          const SizedBox(height: 4),
                          Text('$kCurrencySymbol${item.variant.price.toInt()}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF00A86B))),
                        ],
                      ),
                    ),
                    // Quantity Control
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline, size: 20),
                          onPressed: () => state.updateCartQuantity(item, -1),
                        ),
                        Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline, size: 20),
                          onPressed: () => state.updateCartQuantity(item, 1),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),

            const Divider(height: 32),

            // Coupon Code Section
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: couponController,
                    decoration: const InputDecoration(
                      hintText: 'Enter Coupon (e.g. TRFIRST)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    final err = state.applyCoupon(couponController.text);
                    if (err != null) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.red));
                    }
                  },
                  child: const Text('Apply'),
                ),
              ],
            ),
            if (state.appliedCoupon != null)
              Chip(
                label: Text('Applied: ${state.appliedCoupon!.code}'),
                onDeleted: () => state.removeCoupon(),
              ),

            const SizedBox(height: 24),

            // Bill Summary
            const Text('Bill Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            _billRow('Item Total', '$kCurrencySymbol${state.cartItemTotal.toStringAsFixed(0)}'),
            _billRow('Delivery Fee', state.cartDeliveryFee == 0 ? 'FREE' : '$kCurrencySymbol${state.cartDeliveryFee.toStringAsFixed(0)}'),
            if (state.cartDiscount > 0) _billRow('Discount', '- $kCurrencySymbol${state.cartDiscount.toStringAsFixed(0)}', isGreen: true),
            _billRow('Taxes & Charges (5%)', '$kCurrencySymbol${state.cartTax.toStringAsFixed(1)}'),
            const Divider(),
            _billRow('Grand Total', '$kCurrencySymbol${state.cartGrandTotal.toStringAsFixed(0)}', isBold: true),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        child: ElevatedButton(
          onPressed: state.cartItemTotal < kMinOrderValue
              ? null
              : () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckoutScreen())),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00A86B),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          child: Text(
            state.cartItemTotal < kMinOrderValue
                ? 'MIN ORDER VALUE $kCurrencySymbol${kMinOrderValue.toInt()}'
                : 'PROCEED TO CHECKOUT ($kCurrencySymbol${state.cartGrandTotal.toStringAsFixed(0)})',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  static Widget _billRow(String label, String value, {bool isBold = false, bool isGreen = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isGreen ? const Color(0xFF00A86B) : null,
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== CHECKOUT SCREEN ====================
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  int _currentStep = 0;
  String _paymentMethod = 'UPI';

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Stepper(
        currentStep: _currentStep,
        onStepContinue: () {
          if (_currentStep < 2) {
            setState(() => _currentStep++);
          } else {
            // Place Order Simulation
            final order = state.placeOrder(_paymentMethod);
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => OrderConfirmationScreen(order: order)),
            );
          }
        },
        onStepCancel: () {
          if (_currentStep > 0) setState(() => _currentStep--);
        },
        steps: [
          // Step 1: Address
          Step(
            title: const Text('Delivery Address'),
            content: Column(
              children: [
                ...List.generate(state.addresses.length, (idx) {
                  final addr = state.addresses[idx];
                  return RadioListTile<int>(
                    value: idx,
                    groupValue: state.selectedAddressIndex,
                    title: Text('${addr.name} (${addr.type})'),
                    subtitle: Text(addr.fullAddress),
                    onChanged: (val) => setState(() => state.selectedAddressIndex = val!),
                  );
                }),
              ],
            ),
          ),
          // Step 2: Delivery Slot
          Step(
            title: const Text('Delivery Slot'),
            content: Column(
              children: [
                ListTile(
                  title: const Text('Standard Delivery (30-60 mins)'),
                  leading: Radio<DeliveryType>(
                    value: DeliveryType.standard,
                    groupValue: state.selectedDeliveryType,
                    onChanged: (val) => setState(() => state.selectedDeliveryType = val!),
                  ),
                ),
                ListTile(
                  title: const Text('Express Delivery (15 mins) - +₹40'),
                  leading: Radio<DeliveryType>(
                    value: DeliveryType.express,
                    groupValue: state.selectedDeliveryType,
                    onChanged: (val) => setState(() => state.selectedDeliveryType = val!),
                  ),
                ),
              ],
            ),
          ),
          // Step 3: Payment
          Step(
            title: const Text('Payment Method'),
            content: Column(
              children: ['UPI', 'Credit/Debit Card', 'Net Banking', 'Cash on Delivery'].map((pm) {
                return RadioListTile<String>(
                  value: pm,
                  groupValue: _paymentMethod,
                  title: Text(pm),
                  onChanged: (val) => setState(() => _paymentMethod = val!),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== ORDER CONFIRMATION & TRACKING ====================
class OrderConfirmationScreen extends StatelessWidget {
  final Order order;
  const OrderConfirmationScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, color: Color(0xFF00A86B), size: 90),
              const SizedBox(height: 16),
              const Text('Order Placed Successfully!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Order ID: ${order.id}', style: TextStyle(color: Colors.grey.shade600)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => OrderTrackingScreen(order: order))),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00A86B), foregroundColor: Colors.white),
                child: const Text('TRACK ORDER'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OrderTrackingScreen extends StatelessWidget {
  final Order order;
  const OrderTrackingScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final statuses = OrderStatus.values.where((s) => s != OrderStatus.cancelled).toList();

    return Scaffold(
      appBar: AppBar(title: Text('Track Order #${order.id}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text('Estimated Delivery: ${order.deliveryTimeSlot}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Expanded(
              child: ListView.builder(
                itemCount: statuses.length,
                itemBuilder: (context, idx) {
                  final st = statuses[idx];
                  final isDone = idx <= order.status.index;
                  return Row(
                    children: [
                      Column(
                        children: [
                          Icon(isDone ? Icons.check_circle : Icons.radio_button_unchecked, color: isDone ? const Color(0xFF00A86B) : Colors.grey),
                          if (idx < statuses.length - 1) Container(height: 40, width: 2, color: isDone ? const Color(0xFF00A86B) : Colors.grey.shade300),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Text(st.name.toUpperCase(), style: TextStyle(fontWeight: isDone ? FontWeight.bold : FontWeight.normal)),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== ORDERS & PROFILE SCREENS ====================
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('My Orders')),
      body: state.orders.isEmpty
          ? const Center(child: Text('No orders placed yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.orders.length,
              itemBuilder: (context, idx) {
                final o = state.orders[idx];
                return Card(
                  child: ListTile(
                    title: Text('Order #${o.id}'),
                    subtitle: Text('${o.items.length} Items - $kCurrencySymbol${o.grandTotal.toStringAsFixed(0)}'),
                    trailing: Text(o.status.name.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF00A86B))),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrderTrackingScreen(order: o))),
                  ),
                );
              },
            ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(state.currentUser.name),
            accountEmail: Text(state.currentUser.email),
            currentAccountPicture: CircleAvatar(child: Text(state.currentUser.name[0])),
          ),
          SwitchListTile(
            title: const Text('Dark Mode'),
            value: state.isDarkMode,
            onChanged: (_) => state.toggleTheme(),
          ),
          ListTile(
            leading: const Icon(Icons.support_agent),
            title: const Text('Customer Support'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomerSupportScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
            onTap: () => state.isLoggedIn = false,
          ),
        ],
      ),
    );
  }
}

class CustomerSupportScreen extends StatelessWidget {
  const CustomerSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Customer Support')),
      body: const Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(decoration: InputDecoration(labelText: 'Subject')),
            SizedBox(height: 12),
            TextField(decoration: InputDecoration(labelText: 'Description'), maxLines: 4),
            SizedBox(height: 16),
            ElevatedButton(onPressed: null, child: Text('Submit Ticket')),
          ],
        ),
      ),
    );
  }
}

// ==================== NOTIFICATIONS & AUTH SCREENS ====================
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView.builder(
        itemCount: state.notifications.length,
        itemBuilder: (context, idx) {
          final n = state.notifications[idx];
          return ListTile(
            title: Text(n.title),
            subtitle: Text(n.body),
          );
        },
      ),
    );
  }
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('TR SOLUTIONS', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF00A86B))),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => state.switchRole(UserRole.customer),
                child: const Text('Login as Customer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== DASHBOARDS ====================
class DeliveryDashboardScreen extends StatelessWidget {
  const DeliveryDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery Partner Dashboard')),
      body: const Center(child: Text('Active Deliveries Assigned')),
    );
  }
}

class StoreManagerDashboardScreen extends StatelessWidget {
  const StoreManagerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Store Manager Dashboard')),
      body: const Center(child: Text('Inventory & Stock Fulfillment')),
    );
  }
}

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TR Admin Dashboard')),
      body: const Center(child: Text('System Overview & Analytics')),
    );
  }
}