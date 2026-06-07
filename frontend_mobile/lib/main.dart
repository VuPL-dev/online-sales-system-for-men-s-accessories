import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  runApp(const MenAccessoryApp());
}

class MenAccessoryApp extends StatelessWidget {
  const MenAccessoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aura Premium Accessories',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F0F11),
        primaryColor: const Color(0xFFD4AF37), // Gold
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFD4AF37), // Gold
          secondary: Color(0xFFC0C0C0), // Silver
          surface: Color(0xFF18181C),
          onSurface: Colors.white,
          error: Color(0xFFCF6679),
        ),
        textTheme: const TextTheme(
          titleLarge: TextStyle(fontFamily: 'PlayfairDisplay', fontWeight: FontWeight.bold, color: Color(0xFFD4AF37)),
          bodyMedium: TextStyle(fontFamily: 'Roboto', color: Colors.white70),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1E1E24),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD4AF37), width: 1.5),
          ),
          labelStyle: const TextStyle(color: Colors.white54),
        ),
      ),
      home: const MainGateScreen(),
    );
  }
}

// Global state holding configuration
class AppConfig {
  static String backendUrl = kIsWeb ? "http://localhost:5000/api" : "http://10.0.2.2:5000/api";
  static String? jwtToken;
  static String? userEmail;
}

// Product Model
class Product {
  final int id;
  final String name;
  final String category;
  final double price; // Set to 1000 ₫ as requested
  final IconData icon;
  final String description;
  final Color gradientStart;
  final Color gradientEnd;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.icon,
    required this.description,
    required this.gradientStart,
    required this.gradientEnd,
  });
}

// Cart Item Model
class CartItem {
  final Product product;
  int quantity;
  bool isSelected;

  CartItem({
    required this.product,
    this.quantity = 1,
    this.isSelected = true,
  });
}

// Static list of premium products with price set to 1,000 VND
const List<Product> kDummyProducts = [
  Product(
    id: 1,
    name: "Rolex Submariner Gold",
    category: "Đồng hồ",
    price: 1000.0,
    icon: Icons.watch,
    description: "Đồng hồ mạ vàng 18K sang trọng đẳng cấp thượng lưu.",
    gradientStart: Color(0xFF1E1E1E),
    gradientEnd: Color(0xFF3E2723),
  ),
  Product(
    id: 2,
    name: "Omega Speedmaster Black",
    category: "Đồng hồ",
    price: 1000.0,
    icon: Icons.watch_outlined,
    description: "Đồng hồ phong cách thể thao, nam tính và huyền bí.",
    gradientStart: Color(0xFF111111),
    gradientEnd: Color(0xFF263238),
  ),
  Product(
    id: 3,
    name: "Ví da cá sấu Louis Vuitton",
    category: "Đồ da",
    price: 1000.0,
    icon: Icons.wallet_rounded,
    description: "Ví da nam cao cấp nhập khẩu Pháp, đường chỉ khâu tay tinh xảo.",
    gradientStart: Color(0xFF1E1E1E),
    gradientEnd: Color(0xFF4E342E),
  ),
  Product(
    id: 4,
    name: "Thắt lưng da Hermès Classic",
    category: "Đồ da",
    price: 1000.0,
    icon: Icons.remove_red_eye_outlined, // Representing accessory belt loop
    description: "Thắt lưng da bò nguyên tấm với khóa mạ vàng tinh xảo.",
    gradientStart: Color(0xFF181818),
    gradientEnd: Color(0xFF37474F),
  ),
  Product(
    id: 5,
    name: "Nhẫn Bạch kim đính Kim cương",
    category: "Trang sức",
    price: 1000.0,
    icon: Icons.circle_outlined,
    description: "Nhẫn bạch kim cao cấp đính kim cương thiên nhiên lấp lánh.",
    gradientStart: Color(0xFF1E1E1E),
    gradientEnd: Color(0xFF455A64),
  ),
  Product(
    id: 6,
    name: "Kính mát phi công Ray-Ban",
    category: "Phụ kiện",
    price: 1000.0,
    icon: Icons.face_retouching_natural,
    description: "Kính mát phi công chống tia UV, thể hiện chất ngông quyến rũ.",
    gradientStart: Color(0xFF121212),
    gradientEnd: Color(0xFF2E7D32),
  ),
];

// Gate Screen managing navigation between Login & Main Store
class MainGateScreen extends StatefulWidget {
  const MainGateScreen({super.key});

  @override
  State<MainGateScreen> createState() => _MainGateScreenState();
}

class _MainGateScreenState extends State<MainGateScreen> {
  bool _isLoggedIn = false;

  void _onLoginSuccess() {
    setState(() {
      _isLoggedIn = true;
    });
  }

  void _onLogout() {
    setState(() {
      AppConfig.jwtToken = null;
      AppConfig.userEmail = null;
      _isLoggedIn = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoggedIn && AppConfig.jwtToken != null) {
      return StoreHomeScreen(onLogout: _onLogout);
    }
    return AuthScreen(onLoginSuccess: _onLoginSuccess);
  }
}

// ----------------------------------------------------
// AUTHENTICATION SCREEN (LOGIN / REGISTER / OTP VERIFY)
// ----------------------------------------------------
class AuthScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;
  const AuthScreen({super.key, required this.onLoginSuccess});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _urlController = TextEditingController(text: AppConfig.backendUrl);
  final _otpController = TextEditingController();

  bool _isRegister = false;
  bool _isOtpVerification = false;
  bool _isLoading = false;
  String? _errorMessage;
  String? _pendingEmail;
  String? _receivedMockOtp;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _fullNameController.dispose();
    _urlController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  // Quick auto-login for testing (WOW factor)
  Future<void> _quickTestLogin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      AppConfig.backendUrl = _urlController.text.trim();
    });

    final testEmail = "test_user_${DateTime.now().millisecondsSinceEpoch}@aura.com";
    const testPassword = "password123";

    try {
      // 1. Register dummy account
      final regRes = await http.post(
        Uri.parse('${AppConfig.backendUrl}/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': testEmail,
          'password': testPassword,
          'full_name': 'Khách Hàng Thử Nghiệm'
        }),
      );

      if (regRes.statusCode != 201) {
        final data = jsonDecode(regRes.body);
        throw Exception(data['error'] ?? 'Đăng ký nhanh thất bại');
      }

      final regData = jsonDecode(regRes.body);
      final String mockOtp = regData['mock_otp'];

      // 2. Verify Email automatically in the background
      final verifyRes = await http.post(
        Uri.parse('${AppConfig.backendUrl}/auth/verify-email'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': testEmail,
          'otp': mockOtp,
        }),
      );

      if (verifyRes.statusCode != 200) {
        final data = jsonDecode(verifyRes.body);
        throw Exception(data['error'] ?? 'Xác thực nhanh thất bại');
      }

      // 3. Login immediately
      final loginRes = await http.post(
        Uri.parse('${AppConfig.backendUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': testEmail,
          'password': testPassword,
        }),
      );

      if (loginRes.statusCode == 200) {
        final data = jsonDecode(loginRes.body);
        AppConfig.jwtToken = data['token'];
        AppConfig.userEmail = testEmail;
        widget.onLoginSuccess();
      } else {
        setState(() {
          _errorMessage = "Đăng nhập nhanh thất bại: ${loginRes.body}";
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = "Lỗi kết nối server: $e\n(Hãy đảm bảo bạn chạy Backend và cấu hình đúng địa chỉ URL)";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Regular login or sign up
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      AppConfig.backendUrl = _urlController.text.trim();
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      if (_isRegister) {
        // Register flow
        final regRes = await http.post(
          Uri.parse('${AppConfig.backendUrl}/auth/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': email,
            'password': password,
            'full_name': _fullNameController.text.trim().isNotEmpty ? _fullNameController.text.trim() : null,
          }),
        );

        if (regRes.statusCode != 201) {
          final data = jsonDecode(regRes.body);
          throw Exception(data['error'] ?? 'Đăng ký thất bại');
        }

        final regData = jsonDecode(regRes.body);
        final String mockOtp = regData['mock_otp'];

        setState(() {
          _isOtpVerification = true;
          _pendingEmail = email;
          _receivedMockOtp = mockOtp;
          _isLoading = false;
        });

        // Show a dialog notifying the user about the generated mock OTP
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              title: const Text("Đăng Ký Thành Công"),
              content: Text(
                "Tài khoản của bạn đã được khởi tạo. Vì đây là môi trường thử nghiệm, mã OTP xác thực email của bạn là:\n\n"
                "👉   $mockOtp\n\n"
                "Vui lòng nhập mã này ở màn hình tiếp theo để kích hoạt tài khoản."
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text("TÔI ĐÃ HIỂU", style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
        }
        return;
      }

      // Login Flow
      final loginRes = await http.post(
        Uri.parse('${AppConfig.backendUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      if (loginRes.statusCode == 200) {
        final data = jsonDecode(loginRes.body);
        AppConfig.jwtToken = data['token'];
        AppConfig.userEmail = email;
        widget.onLoginSuccess();
      } else {
        final data = jsonDecode(loginRes.body);
        throw Exception(data['error'] ?? 'Sai tài khoản hoặc mật khẩu');
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll("Exception: ", "");
      });
    } finally {
      setState(() {
        if (!_isOtpVerification) {
          _isLoading = false;
        }
      });
    }
  }

  // OTP Verification Submit
  Future<void> _submitOtp() async {
    final otp = _otpController.text.trim();
    if (otp.isEmpty) {
      setState(() {
        _errorMessage = "Vui lòng nhập mã OTP";
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final verifyRes = await http.post(
        Uri.parse('${AppConfig.backendUrl}/auth/verify-email'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': _pendingEmail,
          'otp': otp,
        }),
      );

      if (verifyRes.statusCode == 200) {
        setState(() {
          _isOtpVerification = false;
          _isRegister = false;
          _emailController.text = _pendingEmail ?? "";
          _passwordController.clear();
          _otpController.clear();
          _errorMessage = null;
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Kích hoạt tài khoản thành công! Vui lòng đăng nhập."),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        final data = jsonDecode(verifyRes.body);
        throw Exception(data['error'] ?? 'Mã xác thực không hợp lệ hoặc đã hết hạn');
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll("Exception: ", "");
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: _isOtpVerification ? _buildOtpForm() : _buildLoginForm(),
          ),
        ),
      ),
    );
  }

  // Form 1: LOGIN or REGISTER
  Widget _buildLoginForm() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Gold brand logo icon
          const Icon(
            Icons.ac_unit, // Luxury abstract look
            size: 80,
            color: Color(0xFFD4AF37),
          ),
          const SizedBox(height: 16),
          const Text(
            "AURA",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              letterSpacing: 4,
              color: Color(0xFFD4AF37),
              fontFamily: 'PlayfairDisplay',
            ),
          ),
          const Text(
            "LUXURY MEN ACCESSORIES",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 2,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 40),
          
          if (_errorMessage != null)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),

          // API Server URL Input
          TextFormField(
            controller: _urlController,
            decoration: const InputDecoration(
              labelText: "Cấu hình Server URL (Backend)",
              prefixIcon: Icon(Icons.dns_outlined, color: Color(0xFFD4AF37)),
              helperText: "Dùng localhost cho Web/Windows, 10.0.2.2 cho Android Emulator",
              helperStyle: TextStyle(fontSize: 10, color: Colors.white30),
            ),
            validator: (val) => val == null || val.isEmpty ? "Vui lòng nhập Server URL" : null,
          ),
          const SizedBox(height: 16),

          if (_isRegister) ...[
            TextFormField(
              controller: _fullNameController,
              decoration: const InputDecoration(
                labelText: "Họ và Tên",
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),
          ],

          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: "Email",
              prefixIcon: Icon(Icons.email_outlined),
            ),
            keyboardType: TextInputType.emailAddress,
            validator: (val) {
              if (val == null || val.isEmpty) return "Vui lòng nhập email";
              if (!val.contains("@")) return "Email không hợp lệ";
              return null;
            },
          ),
          const SizedBox(height: 16),

          TextFormField(
            controller: _passwordController,
            decoration: const InputDecoration(
              labelText: "Mật khẩu",
              prefixIcon: Icon(Icons.lock_outline),
            ),
            obscureText: true,
            validator: (val) => val == null || val.length < 6 ? "Mật khẩu tối thiểu 6 kí tự" : null,
          ),
          const SizedBox(height: 24),

          _isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFFD4AF37)))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD4AF37),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                      ),
                      child: Text(
                        _isRegister ? "ĐĂNG KÝ TÀI KHOẢN" : "ĐĂNG NHẬP",
                        style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _isRegister = !_isRegister;
                          _errorMessage = null;
                        });
                      },
                      style: TextButton.styleFrom(foregroundColor: Colors.white70),
                      child: Text(_isRegister
                          ? "Đã có tài khoản? Đăng nhập ngay"
                          : "Chưa có tài khoản? Đăng ký ngay"),
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: Colors.white24, height: 32),
                    // Quick play button
                    ElevatedButton.icon(
                      onPressed: _quickTestLogin,
                      icon: const Icon(Icons.bolt, color: Colors.amber),
                      label: const Text("VÀO NHANH ĐỂ TEST (Auto Login)"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E1E24),
                        foregroundColor: Colors.amber,
                        side: const BorderSide(color: Colors.amber, width: 1),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  // Form 2: OTP VERIFICATION
  Widget _buildOtpForm() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.mark_email_read_outlined,
          size: 80,
          color: Color(0xFFD4AF37),
        ),
        const SizedBox(height: 16),
        const Text(
          "XÁC THỰC EMAIL",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
            color: Color(0xFFD4AF37),
            fontFamily: 'PlayfairDisplay',
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Mã xác thực đã được gửi tới email:\n${_pendingEmail ?? ''}",
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const SizedBox(height: 24),

        // Show generated OTP code directly to make copy/paste easier (WOW factor)
        if (_receivedMockOtp != null)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.withOpacity(0.3)),
            ),
            child: Column(
              children: [
                const Text(
                  "MÃ OTP THỬ NGHIỆM:",
                  style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1),
                ),
                const SizedBox(height: 8),
                Text(
                  _receivedMockOtp!,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24, letterSpacing: 4),
                ),
              ],
            ),
          ),
        const SizedBox(height: 24),

        if (_errorMessage != null)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.redAccent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
            ),
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ),

        TextFormField(
          controller: _otpController,
          decoration: const InputDecoration(
            labelText: "Nhập mã OTP gồm 6 chữ số",
            prefixIcon: Icon(Icons.password_outlined, color: Color(0xFFD4AF37)),
            hintText: "E.g. 123456",
          ),
          keyboardType: TextInputType.number,
          maxLength: 6,
        ),
        const SizedBox(height: 24),

        _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFFD4AF37)))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ElevatedButton(
                    onPressed: _submitOtp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD4AF37),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 4,
                    ),
                    child: const Text(
                      "XÁC NHẬN KÍCH HOẠT",
                      style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _isOtpVerification = false;
                        _errorMessage = null;
                      });
                    },
                    style: TextButton.styleFrom(foregroundColor: Colors.white60),
                    child: const Text("Quay lại màn hình đăng ký"),
                  ),
                ],
              ),
      ],
    );
  }
}


// ----------------------------------------------------
// MAIN STORE SCREEN (WITH TABS: STORE, CART, PROFILE)
// ----------------------------------------------------
class StoreHomeScreen extends StatefulWidget {
  final VoidCallback onLogout;
  const StoreHomeScreen({super.key, required this.onLogout});

  @override
  State<StoreHomeScreen> createState() => _StoreHomeScreenState();
}

class _StoreHomeScreenState extends State<StoreHomeScreen> {
  int _currentIndex = 0;
  final List<CartItem> _cart = [];

  void _addToCart(Product product) {
    setState(() {
      // Check if product already in cart
      final existingIndex = _cart.indexWhere((item) => item.product.id == product.id);
      if (existingIndex >= 0) {
        _cart[existingIndex].quantity += 1;
      } else {
        _cart.add(CartItem(product: product));
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã thêm "${product.name}" vào giỏ hàng.'),
        backgroundColor: const Color(0xFFD4AF37),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _clearCart() {
    setState(() {
      _cart.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      StoreTab(onAddToCart: _addToCart, onCheckoutDirect: (product) {
        // Direct checkout flow: Add to a temporary list and trigger checkout page
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => OrderSummaryScreen(
              checkoutItems: [CartItem(product: product, quantity: 1)],
              isDirectBuy: true,
            ),
          ),
        );
      }),
      CartTab(
        cartItems: _cart,
        onCartChanged: () => setState(() {}),
        onCheckoutSelected: (selectedItems) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => OrderSummaryScreen(
                checkoutItems: selectedItems,
                isDirectBuy: false,
                onSuccess: _clearCart,
              ),
            ),
          );
        },
      ),
      ProfileTab(onLogout: widget.onLogout),
    ];

    // Compute cart items count for badge
    final int cartBadgeCount = _cart.fold(0, (sum, item) => sum + item.quantity);

    return Scaffold(
      body: tabs[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: const Color(0xFFD4AF37),
        unselectedItemColor: Colors.white54,
        backgroundColor: const Color(0xFF0F0F11),
        type: BottomNavigationBarType.fixed,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.storefront_outlined),
            activeIcon: Icon(Icons.storefront),
            label: 'Cửa hàng',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              label: Text(cartBadgeCount.toString()),
              isLabelVisible: cartBadgeCount > 0,
              backgroundColor: const Color(0xFFD4AF37),
              textColor: Colors.black,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            activeIcon: Badge(
              label: Text(cartBadgeCount.toString()),
              isLabelVisible: cartBadgeCount > 0,
              backgroundColor: const Color(0xFFD4AF37),
              textColor: Colors.black,
              child: const Icon(Icons.shopping_cart),
            ),
            label: 'Giỏ hàng',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Tài khoản',
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------
// TAB 1: STORE / PRODUCT BROWSER
// ----------------------------------------------------
class StoreTab extends StatefulWidget {
  final Function(Product) onAddToCart;
  final Function(Product) onCheckoutDirect;
  const StoreTab({super.key, required this.onAddToCart, required this.onCheckoutDirect});

  @override
  State<StoreTab> createState() => _StoreTabState();
}

class _StoreTabState extends State<StoreTab> {
  String _selectedCategory = "Tất cả";
  final List<String> _categories = ["Tất cả", "Đồng hồ", "Đồ da", "Trang sức", "Phụ kiện"];

  @override
  Widget build(BuildContext context) {
    // Filter dummy products
    final filteredProducts = _selectedCategory == "Tất cả"
        ? kDummyProducts
        : kDummyProducts.where((p) => p.category == _selectedCategory).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "AURA PRESTIGE",
          style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFFD4AF37)),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Elegant Promo banner
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [Color(0xFF2C2A20), Color(0xFF141416)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: const Color(0xFFD4AF37).withOpacity(0.3), width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          "Bộ Sưu Tập Premium",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37)),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Khám phá các phụ kiện nam tinh tế bậc nhất. Ưu đãi đồng giá thử nghiệm 1,000 ₫.",
                          style: TextStyle(fontSize: 12, color: Colors.white60),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.card_membership, color: Color(0xFFD4AF37), size: 40),
                ],
              ),
            ),
          ),

          // Categories horizontal list
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final isSelected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 8.0),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _selectedCategory = cat;
                        });
                      }
                    },
                    selectedColor: const Color(0xFFD4AF37),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.black : Colors.white70,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    backgroundColor: const Color(0xFF1E1E24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                );
              },
            ),
          ),

          // Product Grid
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 0.68,
              ),
              itemCount: filteredProducts.length,
              itemBuilder: (context, index) {
                final product = filteredProducts[index];
                return Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Product graphic with gradient background
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [product.gradientStart, product.gradientEnd],
                              begin: Alignment.bottomLeft,
                              end: Alignment.topRight,
                            ),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                          ),
                          child: Icon(
                            product.icon,
                            size: 60,
                            color: const Color(0xFFD4AF37),
                          ),
                        ),
                      ),
                      
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              product.description,
                              style: const TextStyle(fontSize: 10, color: Colors.white38),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            // Price
                            Text(
                              "1,000 ₫",
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Action buttons
                            Row(
                              children: [
                                // Add to cart
                                Expanded(
                                  flex: 2,
                                  child: OutlinedButton(
                                    onPressed: () => widget.onAddToCart(product),
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(color: const Color(0xFFD4AF37).withOpacity(0.5)),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: EdgeInsets.zero,
                                    ),
                                    child: const Icon(Icons.add_shopping_cart, size: 18, color: Color(0xFFD4AF37)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Buy directly
                                Expanded(
                                  flex: 3,
                                  child: ElevatedButton(
                                    onPressed: () => widget.onCheckoutDirect(product),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFD4AF37),
                                      foregroundColor: Colors.black,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: EdgeInsets.zero,
                                    ),
                                    child: const Text(
                                      "Mua",
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------
// TAB 2: SHOPPING CART SCREEN
// ----------------------------------------------------
class CartTab extends StatefulWidget {
  final List<CartItem> cartItems;
  final VoidCallback onCartChanged;
  final Function(List<CartItem>) onCheckoutSelected;

  const CartTab({
    super.key,
    required this.cartItems,
    required this.onCartChanged,
    required this.onCheckoutSelected,
  });

  @override
  State<CartTab> createState() => _CartTabState();
}

class _CartTabState extends State<CartTab> {
  // Update selection of all items
  void _setAllSelection(bool val) {
    setState(() {
      for (var item in widget.cartItems) {
        item.isSelected = val;
      }
    });
    widget.onCartChanged();
  }

  @override
  Widget build(BuildContext context) {
    final selectedItems = widget.cartItems.where((item) => item.isSelected).toList();
    final double totalAmount = selectedItems.fold(0.0, (sum, item) => sum + (item.product.price * item.quantity));

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "GIỎ HÀNG",
          style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFFD4AF37)),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (widget.cartItems.isNotEmpty)
            TextButton(
              onPressed: () => _setAllSelection(selectedItems.length < widget.cartItems.length),
              child: Text(
                selectedItems.length < widget.cartItems.length ? "Chọn hết" : "Bỏ chọn hết",
                style: const TextStyle(color: Color(0xFFD4AF37), fontSize: 12),
              ),
            ),
        ],
      ),
      body: widget.cartItems.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.white24),
                  SizedBox(height: 16),
                  Text("Giỏ hàng của bạn đang trống", style: TextStyle(color: Colors.white54, fontSize: 16)),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: widget.cartItems.length,
                    itemBuilder: (context, index) {
                      final cartItem = widget.cartItems[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            // Selection Checkbox
                            Checkbox(
                              value: cartItem.isSelected,
                              activeColor: const Color(0xFFD4AF37),
                              checkColor: Colors.black,
                              onChanged: (val) {
                                setState(() {
                                  cartItem.isSelected = val ?? false;
                                });
                                widget.onCartChanged();
                              },
                            ),

                            // Small product icon
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E1E24),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(cartItem.product.icon, color: const Color(0xFFD4AF37), size: 28),
                            ),
                            const SizedBox(width: 12),

                            // Info details
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cartItem.product.name,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "1,000 ₫",
                                    style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),

                            // Quantity manager
                            Row(
                              children: [
                                // Decrease
                                IconButton(
                                  onPressed: () {
                                    setState(() {
                                      if (cartItem.quantity > 1) {
                                        cartItem.quantity--;
                                      } else {
                                        widget.cartItems.removeAt(index);
                                      }
                                    });
                                    widget.onCartChanged();
                                  },
                                  icon: const Icon(Icons.remove_circle_outline, size: 20, color: Colors.white70),
                                ),
                                Text(
                                  cartItem.quantity.toString(),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                // Increase
                                IconButton(
                                  onPressed: () {
                                    setState(() {
                                      cartItem.quantity++;
                                    });
                                    widget.onCartChanged();
                                  },
                                  icon: const Icon(Icons.add_circle_outline, size: 20, color: Color(0xFFD4AF37)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // Cart bottom Checkout panel
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF131317),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.4),
                        blurRadius: 10,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Đã chọn: ${selectedItems.fold(0, (sum, item) => sum + item.quantity)} món",
                              style: const TextStyle(color: Colors.white60, fontSize: 14),
                            ),
                            Row(
                              children: [
                                const Text("Tổng thanh toán: ", style: TextStyle(color: Colors.white, fontSize: 16)),
                                Text(
                                  "${totalAmount.toInt().toString().replaceAllMapped(RegExp(r'(\d{3})+(?!\d)'), (Match m) => '${m[0]},')} ₫",
                                  style: const TextStyle(
                                    color: Color(0xFFD4AF37),
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            )
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: selectedItems.isEmpty
                                ? null
                                : () => widget.onCheckoutSelected(selectedItems),
                            icon: const Icon(Icons.qr_code_2, size: 22, color: Colors.white),
                            label: const Text(
                              "THANH TOÁN NGAY",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: 1),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF006A4E),
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey[800],
                              disabledForegroundColor: Colors.white24,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ----------------------------------------------------
// TAB 3: PROFILE & APP CONFIGURATION
// ----------------------------------------------------
class ProfileTab extends StatefulWidget {
  final VoidCallback onLogout;
  const ProfileTab({super.key, required this.onLogout});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  String _serverStatus = "Đang kiểm tra...";
  Color _statusColor = Colors.grey;

  @override
  void initState() {
    super.initState();
    _checkHealth();
  }

  Future<void> _checkHealth() async {
    try {
      final res = await http.get(Uri.parse('${AppConfig.backendUrl}/health')).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        setState(() {
          _serverStatus = "CONNECTED (Đã kết nối)";
          _statusColor = Colors.green;
        });
      } else {
        setState(() {
          _serverStatus = "DISCONNECTED (Mã lỗi ${res.statusCode})";
          _statusColor = Colors.red;
        });
      }
    } catch (e) {
      setState(() {
        _serverStatus = "DISCONNECTED (Không kết nối được server)";
        _statusColor = Colors.red;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "CÀI ĐẶT & TÀI KHOẢN",
          style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFFD4AF37)),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // User Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF18181C),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFD4AF37),
                  radius: 30,
                  child: Icon(Icons.person, color: Colors.black, size: 35),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Khách Hàng",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppConfig.userEmail ?? "guest@aura.com",
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const Text("CẤU HÌNH HỆ THỐNG", style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),

          // Server details
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF18181C),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Địa chỉ API Server:", style: TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 4),
                Text(AppConfig.backendUrl, style: const TextStyle(fontWeight: FontWeight.bold)),
                const Divider(color: Colors.white12, height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Trạng thái kết nối:", style: TextStyle(color: Colors.white54, fontSize: 12)),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: _statusColor),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _serverStatus,
                          style: TextStyle(color: _statusColor, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          ElevatedButton.icon(
            onPressed: _checkHealth,
            icon: const Icon(Icons.refresh),
            label: const Text("Kiểm Tra Lại Kết Nối"),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E1E24),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 40),

          // Log out
          ElevatedButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
            label: const Text("ĐĂNG XUẤT"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent.withOpacity(0.2),
              foregroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Colors.redAccent, width: 0.5),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------
// ORDER SUMMARY & VIETQR BANK TRANSFER FLOW
// ----------------------------------------------------
class OrderSummaryScreen extends StatefulWidget {
  final List<CartItem> checkoutItems;
  final bool isDirectBuy;
  final VoidCallback? onSuccess;

  const OrderSummaryScreen({
    super.key,
    required this.checkoutItems,
    required this.isDirectBuy,
    this.onSuccess,
  });

  @override
  State<OrderSummaryScreen> createState() => _OrderSummaryScreenState();
}

class _OrderSummaryScreenState extends State<OrderSummaryScreen> {
  bool _isProcessing = false;
  String? _statusMessage;

  Future<void> _payWithPayOS() async {
    if (AppConfig.jwtToken == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng đăng nhập lại (Hết hạn Token)')),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
      _statusMessage = "Đang tạo đơn hàng với PayOS...";
    });

    final double totalAmount = widget.checkoutItems.fold(0.0, (sum, item) => sum + (item.product.price * item.quantity));

    try {
      final orderItemsPayload = widget.checkoutItems.map((item) => {
        "product_id": null,
        "quantity": item.quantity,
        "unit_price": item.product.price,
      }).toList();

      final res = await http.post(
        Uri.parse('${AppConfig.backendUrl}/payment/create-payos'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${AppConfig.jwtToken}',
        },
        body: jsonEncode({
          "address_id": null,
          "total_amount": totalAmount,
          "payment_method": "BANK_TRANSFER",
          "items": orderItemsPayload,
        }),
      );

      if (res.statusCode != 201) {
        throw Exception("Không thể tạo đơn hàng PayOS (Mã lỗi ${res.statusCode}): ${res.body}");
      }

      final data = jsonDecode(res.body);
      final String checkoutUrl = data['checkoutUrl'];

      if (mounted) {
        if (kIsWeb) {
          final uri = Uri.parse(checkoutUrl);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri);
            if (widget.onSuccess != null) {
              widget.onSuccess!();
            }
          }
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PayosWebViewScreen(
                payUrl: checkoutUrl,
                onPaymentDone: widget.onSuccess,
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Lỗi tạo đơn hàng"),
            content: Text("Chi tiết:\n$e"),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text("Đóng"),
              ),
            ],
          ),
        );
      }
    } finally {
      setState(() {
        _isProcessing = false;
        _statusMessage = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final double totalAmount = widget.checkoutItems.fold(0.0, (sum, item) => sum + (item.product.price * item.quantity));

    return Scaffold(
      appBar: AppBar(
        title: const Text("TỔNG QUAN ĐƠN HÀNG"),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Danh Sách Vật Phẩm Mua",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37)),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: widget.checkoutItems.length,
                itemBuilder: (context, index) {
                  final item = widget.checkoutItems[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF18181C),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(item.product.icon, color: const Color(0xFFD4AF37)),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Text(
                                  "${item.product.price.toInt()} ₫  x  ${item.quantity}",
                                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            "${(item.product.price * item.quantity).toInt()} ₫",
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFD4AF37)),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            const Divider(color: Colors.white24),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Phương thức thanh toán:", style: TextStyle(color: Colors.white60)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF006A4E),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.account_balance, size: 12, color: Colors.white),
                      SizedBox(width: 4),
                      Text("Chuyển khoản QR", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Tạm tính:", style: TextStyle(color: Colors.white60)),
                Text("${totalAmount.toInt()} ₫", style: const TextStyle(color: Colors.white)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Phí giao hàng:", style: TextStyle(color: Colors.white60)),
                const Text("Miễn phí", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
              ],
            ),
            const Divider(color: Colors.white24, height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Tổng số tiền:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(
                  "${totalAmount.toInt().toString().replaceAllMapped(RegExp(r'(\d{3})+(?!\d)'), (Match m) => '${m[0]},')} ₫",
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37)),
                ),
              ],
            ),
            const SizedBox(height: 32),
            
            if (_isProcessing) ...[
              Center(
                child: Column(
                  children: [
                    const CircularProgressIndicator(color: Color(0xFFD4AF37)),
                    const SizedBox(height: 16),
                    Text(_statusMessage ?? "Đang xử lý...", style: const TextStyle(color: Colors.white60)),
                  ],
                ),
              ),
            ] else ...[
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _payWithPayOS,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF006A4E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_2, size: 22),
                  label: const Text(
                    "THANH TOÁN PAYOS",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// PAYOS WEBVIEW PAYMENT SCREEN
// ============================================================================
class PayosWebViewScreen extends StatefulWidget {
  final String payUrl;
  final VoidCallback? onPaymentDone;

  const PayosWebViewScreen({super.key, required this.payUrl, this.onPaymentDone});

  @override
  State<PayosWebViewScreen> createState() => _PayosWebViewScreenState();
}

class _PayosWebViewScreenState extends State<PayosWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() { _isLoading = true; });
          },
          onPageFinished: (String url) {
            setState(() { _isLoading = false; });
          },
          onNavigationRequest: (NavigationRequest request) {
            if (request.url.contains('/payos-return') || request.url.contains('/payos-cancel') || request.url.contains('status=CANCELLED') || request.url.contains('status=PAID')) {
              final uri = Uri.parse(request.url);
              final status = uri.queryParameters['status'];
              final cancel = uri.queryParameters['cancel'];
              
              if (mounted) {
                final isSuccess = status == 'PAID';
                final isCancel = cancel == 'true' || status == 'CANCELLED';

                if (isSuccess && widget.onPaymentDone != null) {
                  widget.onPaymentDone!();
                }

                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (ctx) => AlertDialog(
                    title: Text(
                      isSuccess ? '✅ Thanh toán thành công!' : (isCancel ? '⚠️ Đã hủy thanh toán' : '❌ Thanh toán thất bại'),
                      style: TextStyle(
                        color: isSuccess ? Colors.green : (isCancel ? Colors.orange : Colors.red),
                      ),
                    ),
                    content: Text(
                      isSuccess
                        ? 'Đơn hàng của bạn đã được thanh toán thành công qua PayOS.\nHệ thống đang tự động xử lý.'
                        : (isCancel ? 'Bạn đã hủy quá trình thanh toán.' : 'Thanh toán không thành công. Vui lòng thử lại.'),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          // Pop everything (dialog + WebView + OrderSummary) back to Home
                          Navigator.of(context).popUntil((route) => route.isFirst);
                        },
                        child: Text(isSuccess ? "VỀ CỬA HÀNG" : "ĐÓNG", style: const TextStyle(color: Color(0xFFD4AF37))),
                      ),
                    ],
                  ),
                );
              }
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.payUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thanh toán an toàn', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF006A4E), // MB Bank/VietQR green theme
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Hủy thanh toán?'),
                content: const Text('Bạn có chắc muốn hủy thanh toán hiện tại?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('TIẾP TỤC THANH TOÁN'),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).pop();
                    },
                    child: const Text('HỦY', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFF006A4E)),
                  SizedBox(height: 16),
                  Text("Đang tải cổng thanh toán...", style: TextStyle(color: Colors.black54)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// MOMO WEBVIEW PAYMENT SCREEN
// ============================================================================
class MomoWebViewScreen extends StatefulWidget {
  final String payUrl;
  const MomoWebViewScreen({super.key, required this.payUrl});

  @override
  State<MomoWebViewScreen> createState() => _MomoWebViewScreenState();
}

class _MomoWebViewScreenState extends State<MomoWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() { _isLoading = true; });
          },
          onPageFinished: (String url) {
            setState(() { _isLoading = false; });
          },
          onNavigationRequest: (NavigationRequest request) {
            // Intercept momo-return URL to detect payment completion
            if (request.url.contains('/momo-return')) {
              final uri = Uri.parse(request.url);
              final resultCode = uri.queryParameters['resultCode'];
              if (mounted) {
                Navigator.of(context).pop(); // Close WebView
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (ctx) => AlertDialog(
                    title: Text(
                      resultCode == '0' ? '✅ Thanh toán thành công!' : '❌ Thanh toán thất bại',
                      style: TextStyle(
                        color: resultCode == '0' ? Colors.green : Colors.red,
                      ),
                    ),
                    content: Text(
                      resultCode == '0'
                        ? 'Đơn hàng của bạn đã được thanh toán thành công qua MoMo.\nĐơn hàng sẽ được xử lý ngay.'
                        : 'Thanh toán không thành công. Vui lòng thử lại.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          Navigator.of(context).pop(); // Back to store
                        },
                        child: const Text("QUAY VỀ CỬA HÀNG", style: TextStyle(color: Color(0xFFD4AF37))),
                      ),
                    ],
                  ),
                );
              }
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.payUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thanh toán MoMo', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFFA50064), // MoMo pink
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Hủy thanh toán?'),
                content: const Text('Bạn có chắc muốn hủy thanh toán MoMo?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('TIẾP TỤC THANH TOÁN'),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).pop();
                    },
                    child: const Text('HỦY', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFFA50064)),
                  SizedBox(height: 16),
                  Text(
                    'Đang tải cổng thanh toán MoMo...',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
