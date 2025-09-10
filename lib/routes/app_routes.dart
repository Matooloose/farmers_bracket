import '../presentation/shop_screen/shop_screen.dart';
import '../presentation/address_book_screen/address_book_screen.dart';
import '../presentation/support_screen/support_screen.dart';
import '../presentation/faq_screen/faq_screen.dart';
import '../presentation/auth/login_screen/login_route_screen.dart';
import 'package:flutter/material.dart';
import '../presentation/customer_home_screen/customer_home_screen.dart';
import '../presentation/product_detail_screen/product_detail_screen.dart';
import '../presentation/shopping_cart_screen/shopping_cart_screen.dart';
import '../presentation/messages_screen/messages_screen.dart';
import '../presentation/notifications_screen/notifications_screen.dart';
import '../presentation/checkout_screen/checkout_screen.dart';
import '../presentation/product_listing_screen/product_listing_screen.dart' as pls;
import '../presentation/auth/login_screen/login_screen.dart';
import '../presentation/auth/registration_screen/registration_screen.dart';
import '../presentation/profile_screen/profile_screen.dart';
import '../presentation/order_detail_screen/order_detail_screen.dart';
import '../presentation/farm_profile_screen/farm_profile_screen.dart';

import '../presentation/filter_screen/filter_screen.dart';
import '../presentation/settings_screen/settings_screen.dart';

class AppRoutes {
  static const String shop = '/shop';
  static const String addressBook = '/address_book';
  static const String support = '/support';
  static const String faq = '/faq';
  static const String login = '/login';
  static const String initial = '/';
  static const String customerHome = '/customer-home-screen';
  static const String productDetail = '/product-detail-screen';
  static const String shoppingCart = '/shopping-cart-screen';
  static const String messages = '/messages-screen';
  static const String checkout = '/checkout-screen';
  static const String productListing = '/product-listing-screen';

  // Notifications
  static const String notifications = '/notifications-screen';

  // Auth and profile
  static const String loginScreen = '/login-screen';
  static const String registrationScreen = '/registration-screen';
  static const String register = '/register';
  static const String profileScreen = '/profile-screen';

  // Other screens
  static const String orderDetailScreen = '/order-detail-screen';
  static const String farmProfileScreen = '/farm-profile-screen';
  static const String filterScreen = '/filter-screen';

  // Settings
  static const String settings = '/settings';

  static Map<String, WidgetBuilder> routes = {
  shop: (context) => const ShopScreen(),
  addressBook: (context) => const AddressBookScreen(),
  support: (context) => const SupportScreen(),
  faq: (context) => const FaqScreen(),
  login: (context) => const LoginRouteScreen(),
    // Home and product
    customerHome: (context) => const CustomerHomeScreen(),
    productDetail: (context) => const ProductDetailScreen(),
    productListing: (context) => const pls.ProductListingScreen(),

    // Cart and checkout
    shoppingCart: (context) => const ShoppingCartScreen(),
    checkout: (context) => const CheckoutScreen(),

  // Messaging
  messages: (context) => const MessagesScreen(),
  notifications: (context) => const NotificationsScreen(),

    // Auth
    loginScreen: (context) => const LoginScreen(),
    registrationScreen: (context) => const RegistrationScreen(),
    register: (context) => const RegistrationScreen(),

    // Profile and details
    profileScreen: (context) => const ProfileScreen(),
    orderDetailScreen: (context) => const OrderDetailScreen(),
    farmProfileScreen: (context) => const FarmProfileScreen(),
  filterScreen: (context) => const FilterScreen(),

  // Settings
  settings: (context) => const SettingsScreen(),
  };
}
