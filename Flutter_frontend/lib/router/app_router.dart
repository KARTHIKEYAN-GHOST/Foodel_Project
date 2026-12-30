import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../dio/dio.dart';
import '../login/login_page.dart';
import '../login/otp_page.dart';
import '../restaurant/restaurant_list.dart';
import '../restaurant/restaurant_menu.dart';
import '../cart/cart_page.dart';
import '../razorpay/payment_page.dart';


GoRouter createAppRouter(
  {
    required ApiClient apiClient,
    required bool isLoggedIn
  }
)
{
  return GoRouter(
    initialLocation: isLoggedIn ? "/restaurant" : "/loginPage",
    routes: [
      GoRoute(
        path: "/loginPage",
        builder: (context, state) {
          return LoginPage(apiClient: apiClient);
        },
      ),
      GoRoute(
        path: "/otpPage",
        builder: (context, state) {
          final mobileNumber = state.extra as String;
          return OtpPage(mobileNumber: mobileNumber, apiClient: apiClient);
        },
      ),
      GoRoute(
        path: "/restaurant",
        builder: (context, state) {
          return RestaurantListPage(apiClient: apiClient);
        },
      ),
      GoRoute(
        path: "/restaurantMenu",
        builder: (context, state) {
          final restaurant = state.extra as String;
          return RestaurantMenuPage(apiClient: apiClient, restaurant: restaurant);
        },
      ),
      GoRoute(
        path: "/cartPage",
        builder: (context, state) {
          return CartPage(apiClient: apiClient);
        },
      ),
      GoRoute(
        path: "/paymentPage",
        builder: (context, state) {
          Map<String, dynamic> data = state.extra as Map<String, dynamic>;
          return PaymentPage(apiClient: apiClient, items: data["items"], itemPrice: data["itemPrice"]);
        },
      )
    ],
    errorBuilder: (context, state) {
      return Scaffold(
        body: Center(
          child: Text("Page Not Found."),
        ),
      );
    },
  );
}