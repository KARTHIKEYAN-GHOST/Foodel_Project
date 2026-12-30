import 'package:dio/dio.dart';
import '../auth/pkce.dart';
import '../auth/token_storage.dart';
import 'auth_interceptor.dart';
import 'dart:convert';
import '../config/app_config.dart';

class ApiClient {
  static String baseUrl = AppConfig.baseUrl;
  static const String clientId = 'r5ii0a61ae';
  static const String redirectUri = 'foodel://oauth/callback';
  static const String scope = 'openid all';

  late final Dio dio;
  late final Dio tokenDio;
  final TokenStorage tokenStorage = TokenStorage();

  ApiClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    tokenDio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
      ),
    );

    dio.interceptors.add(
      AuthInterceptor(
        dio: dio,
        tokenStorage: tokenStorage,
        refreshAccessToken: refreshAccessToken,
        onAuthenticationFailed: clearAuthentication,
      ),
    );
  }

  Future<bool> initialize() async {
    final accessToken = await tokenStorage.getAccessToken();

    if (accessToken != null && accessToken.isNotEmpty) {
      return true;
    }

    return refreshAccessToken();
  }

  Future<Response> requestOtp(String mobileNumber) async {
    return dio.post(
      '/api/method/food_delivery.food_delivery.api.auth.request_otp',
      data: {
        'mobile_number': mobileNumber,
      },
    );
  }

  Future<Response> verifyOtp(String mobileNumber, String otp) async {
    return dio.post(
      '/api/method/food_delivery.food_delivery.api.auth.verify_otp',
      data: {
        'mobile_number': mobileNumber,
        'otp': otp,
      },
    );
  }

  Future<void> authenticateWithRequestToken(String requestToken) async {
    final pkce = Pkce.generate();
    final state = Pkce.generateState();

    final response = await dio.get(
      '/api/method/food_delivery.food_delivery.api.auth.oauth_authorize',
      queryParameters: {
        'ticket': requestToken,
        'client_id': clientId,
        'redirect_uri': redirectUri,
        'response_type': 'code',
        'scope': scope,
        'state': state,
        'code_challenge': pkce.challenge,
        'code_challenge_method': 'S256',
      },
    );

    final responseData = response.data;
    final data = responseData is Map ? responseData['message'] : null;

    if (data is! Map || data['success'] != true) {
      throw Exception('OAuth authorization failed.');
    }

    if (data['state'] != state) {
      throw Exception('OAuth state validation failed.');
    }

    final code = data['code'];

    if (code is! String || code.isEmpty) {
      throw Exception('Authorization code not received.');
    }

    await exchangeCodeForToken(code, pkce.verifier);
  }

  Future<void> exchangeCodeForToken(
    String code,
    String codeVerifier,
  ) async {
    final response = await tokenDio.post(
      '/api/method/frappe.integrations.oauth2.get_token',
      data: {
        'grant_type': 'authorization_code',
        'code': code,
        'client_id': clientId,
        'redirect_uri': redirectUri,
        'code_verifier': codeVerifier,
      },
    );

    final responseData = response.data;
    final data = responseData is Map && responseData['message'] is Map
        ? responseData['message']
        : responseData;

    if (data is! Map) {
      throw Exception('Invalid OAuth token response.');
    }

    final accessToken = data['access_token'];
    final refreshToken = data['refresh_token'];

    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty) {
      throw Exception('OAuth token exchange failed.');
    }

    await tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  Future<bool> refreshAccessToken() async {
    final refreshToken = await tokenStorage.getRefreshToken();

    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    try {
      final response = await tokenDio.post(
        '/api/method/frappe.integrations.oauth2.get_token',
        data: {
          'grant_type': 'refresh_token',
          'refresh_token': refreshToken,
          'client_id': clientId,
        },
      );

      final responseData = response.data;
      final data = responseData is Map && responseData['message'] is Map
          ? responseData['message']
          : responseData;

      if (data is! Map) {
        await tokenStorage.clearTokens();
        return false;
      }

      final newAccessToken = data['access_token'];
      final newRefreshToken = data['refresh_token'];

      if (newAccessToken is! String ||
          newAccessToken.isEmpty ||
          newRefreshToken is! String ||
          newRefreshToken.isEmpty) {
        await tokenStorage.clearTokens();
        return false;
      }

      await tokenStorage.saveTokens(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
      );

      return true;
    } catch (e) {
      await tokenStorage.clearTokens();
      return false;
    }
  }

  Future<void> clearAuthentication() async {
    await tokenStorage.clearTokens();
  }

  Future<void> logout() async {
    try {
      await dio.post(
        '/api/method/food_delivery.food_delivery.api.auth.logout',
      );
    } catch (e) {
      return;
    } finally {
      await tokenStorage.clearTokens();
    }
  }

  Future<Response> listRestaurant(double latitude, double longitude) async {
    return dio.get(
      '/api/method/food_delivery.food_delivery.api.restaurant.get_restaurant',
      queryParameters: {
        "lat": latitude,
        "lon": longitude
      }
    );
  }

  Future<Response> getRestaurantItems(String restaurant) async {
    return dio.get(
      '/api/method/food_delivery.food_delivery.api.restaurant.get_restaurant_items',
      queryParameters: {
        'restaurant': restaurant,
      },
    );
  }

  Future<Response> getUser() async {
    return dio.get(
      '/api/method/food_delivery.food_delivery.api.auth.get_user'
    );
  }

  Future<Response> createPaymentOrder(List<Map<String, dynamic>> items) async {
    return dio.post(
      '/api/method/food_delivery.food_delivery.api.payment.create_order',
      data: {
        'items_json': jsonEncode(items),
      },
    );
  }

  Future<Response> getPaymentStatus(String paymentRequest) async {
    return dio.post(
      '/api/method/food_delivery.food_delivery.api.payment.get_payment_status',
      data: {
        'payment_request': paymentRequest
      },
    );
}

  // Future<Response> listCart() async {
  //   return dio.get(
  //     '/api/method/food_delivery.food_delivery.api.cart.get_cart_items',
  //   );
  // }

  // Future<Response> addToCart(
  //   String restaurant,
  //   String itemName,
  //   double itemPrice,
  // ) async {
  //   return dio.post(
  //     '/api/method/food_delivery.food_delivery.api.cart.update_cart',
  //     data: {
  //       'restaurant_name': restaurant,
  //       'item_name': itemName,
  //       'item_price': itemPrice,
  //     },
  //   );
  // }

  // Future<Response> reduceCartItem(
  //   String restaurant,
  //   String itemName,
  // ) async {
  //   return dio.post(
  //     '/api/method/food_delivery.food_delivery.api.cart.reduce_cart_item',
  //     data: {
  //       'restaurant_name': restaurant,
  //       'item_name': itemName,
  //     },
  //   );
  // }

  // Future<Response> removeCartItem(
  //   String restaurant,
  //   String itemName,
  // ) async {
  //   return dio.post(
  //     '/api/method/food_delivery.food_delivery.api.cart.remove_cart_item',
  //     data: {
  //       'restaurant_name': restaurant,
  //       'item_name': itemName,
  //     },
  //   );
  // }
}