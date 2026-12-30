import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../dio/dio.dart';
import '../cart/cart_provider.dart';

class OtpPage extends ConsumerStatefulWidget {
  final String mobileNumber;
  final ApiClient apiClient;

  const OtpPage({
    super.key,
    required this.mobileNumber,
    required this.apiClient,
  });

  @override
  ConsumerState<OtpPage> createState() {
    return OtpState();
  }
}

class OtpState extends ConsumerState<OtpPage> {
  final TextEditingController otpController = TextEditingController();
  bool isLoading = false;

  Future<void> verifyOtp() async {
    if (isLoading) return;

    final otp = otpController.text.trim();

    if (!RegExp(r'^[0-9]{6}$').hasMatch(otp)) {
      showMessage('Enter a valid 6-digit OTP.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await widget.apiClient.verifyOtp(
        widget.mobileNumber,
        otp,
      );

      final responseData = response.data;
      final data =
          responseData is Map ? responseData['message'] : null;

      if (data is! Map || data['success'] != true) {
        if (mounted) {
          showMessage(
            data is Map
                ? data['message']?.toString() ?? 'OTP verification failed.'
                : 'OTP verification failed.',
          );
        }
        return;
      }

      final requestToken = data['oauth_ticket'];

      if (requestToken is! String || requestToken.isEmpty) {
        throw Exception('OAuth ticket was not received.');
      }

      await widget.apiClient.authenticateWithRequestToken(requestToken);

      await ref.read(cartProvider.notifier).switchUser();

      if (!mounted) {
        return;
      }

      context.go('/restaurant');
      
    } catch (e) {
      if (mounted) {
        showMessage('Authentication failed. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify OTP'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Enter OTP',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text('OTP sent to ${widget.mobileNumber}'),
            const SizedBox(height: 30),
            TextField(
              controller: otpController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              enabled: !isLoading,
              decoration: const InputDecoration(
                labelText: 'OTP',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isLoading ? null : verifyOtp,
                child: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Verify OTP'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}