import 'dart:async';
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../dio/dio.dart';

class PaymentPage extends StatefulWidget {
  final ApiClient apiClient;
  final List<Map<String, dynamic>> items;
  final double itemPrice;

  const PaymentPage({
    super.key,
    required this.apiClient,
    required this.items,
    required this.itemPrice,
  });

  @override
  State<PaymentPage> createState() => PaymentPageState();
}

class PaymentPageState extends State<PaymentPage> {
  late final Razorpay razorpay;
  bool isLoading = false;
  bool paymentCompleted = false;
  bool paymentPending = false;
  bool checkoutOpen = false;
  String? paymentRequest;
  Timer? statusTimer;
  int statusChecks = 0;

  @override
  void initState() {
    super.initState();
    razorpay = Razorpay();
    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, handlePaymentSuccess);
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, handlePaymentError);
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, handleExternalWallet);
  }

  Future<void> makePayment() async {
    if (isLoading || paymentCompleted || checkoutOpen || paymentPending) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final response = await widget.apiClient.createPaymentOrder(widget.items);
      final responseData = response.data;
      final data = responseData is Map ? responseData['message'] : null;

      if (data is! Map || data['key_id'] == null || data['order_id'] == null || data['payment_request'] == null || data['amount'] == null) {
        throw Exception('Invalid payment order response.');
      }

      paymentRequest = data['payment_request'].toString();

      if (!mounted) {
        return;
      }

      setState(() {
        checkoutOpen = true;
      });

      razorpay.open({
        'key': data['key_id'],
        'amount': data['amount'],
        'currency': data['currency'] ?? 'INR',
        'order_id': data['order_id'],
        'name': 'Foodel',
        'description': 'Food order payment',
        'timeout': 300,
      });
    } catch (e) {
      if (mounted) {
        showMessage('Unable to start payment. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> handlePaymentSuccess(
    PaymentSuccessResponse response,
  ) async {
    checkoutOpen = false;

    if (paymentRequest == null) {
      if (mounted) {
        showMessage(
          'Payment was submitted, but its reference is unavailable. Check your payment status.',
        );
      }
      return;
    }

    if (!mounted) return;

    setState(() {
      isLoading = true;
      paymentPending = true;
      statusChecks = 0;
    });

    await checkPaymentStatus();
  }

  Future<void> checkPaymentStatus() async {
    final requestName = paymentRequest;

    if (requestName == null || !mounted) return;

    try {
      final response = await widget.apiClient.getPaymentStatus(requestName);
      final responseData = response.data;
      final data = responseData is Map ? responseData['message'] : null;

      if (data is Map) {
        final status = data['status']?.toString();

        if (status == 'Paid') {
          statusTimer?.cancel();

          if (!mounted) return;

          setState(() {
            isLoading = false;
            paymentPending = false;
            paymentCompleted = true;
          });

          showMessage('Payment confirmed by Frappe.');
          return;
        }

        if (status == 'Failed') {
          statusTimer?.cancel();

          if (!mounted) return;

          setState(() {
            isLoading = false;
            paymentPending = false;
          });

          showMessage(
            'The payment request failed. Check the Razorpay payment status before trying again.',
          );
          return;
        }
      }
    } catch (_) {}

    statusChecks++;

    if (statusChecks >= 30) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        paymentPending = true;
      });

      showMessage(
        'Payment confirmation is delayed. Your payment may still be processing. Check its status before retrying.',
      );
      return;
    }

    statusTimer?.cancel();
    statusTimer = Timer(
      const Duration(seconds: 2),
      checkPaymentStatus,
    );
  }

  void handlePaymentError(PaymentFailureResponse response) {
    checkoutOpen = false;

    if (!mounted) return;

    showMessage(
      'Checkout reported a payment failure. Check the payment status before trying again.',
    );

    if (paymentRequest != null) {
      setState(() {
        paymentPending = true;
        isLoading = true;
        statusChecks = 0;
      });

      checkPaymentStatus();
    }
  }

  void handleExternalWallet(ExternalWalletResponse response) {
    if (!mounted) return;

    showMessage(
      'Selected wallet: ${response.walletName}',
    );
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    statusTimer?.cancel();
    razorpay.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Payment',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: paymentCompleted
            ? const Text('Payment completed successfully.')
            : paymentPending && !isLoading
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Payment confirmation is pending.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            isLoading = true;
                            statusChecks = 0;
                          });
                          checkPaymentStatus();
                        },
                        child: const Text('Check Payment Status'),
                      ),
                    ],
                  )
                : isLoading
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: makePayment,
                        child: Text(
                          'Pay ${widget.itemPrice.toStringAsFixed(2)}',
                        ),
                      ),
      ),
    );
  }
}