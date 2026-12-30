import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../dio/dio.dart';

class LoginPage extends StatefulWidget {
  final ApiClient apiClient;

  const LoginPage({
    super.key,
    required this.apiClient,
  });

  @override
  State<StatefulWidget> createState() {
    return LoginState();
  }
}

class LoginState extends State<LoginPage> {
  final TextEditingController mobileController = TextEditingController();
  bool isLoading = false;

  Future<void> sendOtp() async {
    if (isLoading) {
      return;
    }

    final mobileNumber = mobileController.text.trim();

    if (!RegExp(r'^[0-9]{10}$').hasMatch(mobileNumber)) {
      showMessage('Enter a valid 10-digit mobile number.');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final response = await widget.apiClient.requestOtp(mobileNumber);
      final responseData = response.data;
      final data = responseData is Map ? responseData['message'] : null;

      if (!mounted) {
        return;
      }

      if (data is Map && data['success'] == true) {
        context.go('/otpPage', extra: mobileNumber);
      } else {
        showMessage('Cannot send OTP.');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Something went wrong.');
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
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
    mobileController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Foodel'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Login',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            TextField(
              controller: mobileController,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              enabled: !isLoading,
              decoration: const InputDecoration(
                labelText: 'Mobile Number',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isLoading ? null : sendOtp,
                child: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(),
                      )
                    : const Text('Send OTP'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}