import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../domain/repositories/auth_repository.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/app_primary_button.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  int _currentStep = 0; // 0: Enter Email, 1: Enter OTP, 2: Reset Password
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _sendOtp() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _errorMessage = 'Vui lòng nhập Email.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await sl<AuthRepository>().forgotPassword(email);
      setState(() {
        _currentStep = 1;
      });
      _showSnackBar('Mã OTP đã được gửi đến Email của bạn.', isError: false);
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _verifyOtp() {
    final otp = _otpController.text.trim();
    if (otp.length < 6) {
      setState(() => _errorMessage = 'Mã OTP không hợp lệ (yêu cầu 6 chữ số).');
      return;
    }
    setState(() {
      _currentStep = 2;
      _errorMessage = null;
    });
  }

  void _resetPassword() async {
    final email = _emailController.text.trim();
    final otp = _otpController.text.trim();
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (newPassword.length < 6) {
      setState(() => _errorMessage = 'Mật khẩu mới phải từ 6 ký tự.');
      return;
    }

    if (newPassword != confirmPassword) {
      setState(() => _errorMessage = 'Mật khẩu xác nhận không khớp.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await sl<AuthRepository>().resetPassword(email, otp, newPassword, confirmPassword);
      _showSnackBar('Đặt lại mật khẩu thành công! Bạn có thể đăng nhập.', isError: false);
      Navigator.of(context).pop(); // Back to login
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Đặt lại mật khẩu',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.backgroundGradient,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  _buildHeader(),
                  const SizedBox(height: 30),
                  _buildStepContent(),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: AppColors.error, fontSize: 13),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _buildButton(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    String title = '';
    String description = '';

    if (_currentStep == 0) {
      title = 'Quên mật khẩu? 🔑';
      description = 'Đừng lo lắng! Nhập email tài khoản của bạn dưới đây, chúng tôi sẽ gửi mã OTP để đặt lại mật khẩu.';
    } else if (_currentStep == 1) {
      title = 'Xác minh OTP ✉️';
      description = 'Vui lòng nhập mã OTP gồm 6 chữ số đã được gửi đến địa chỉ email:\n${_emailController.text}';
    } else {
      title = 'Mật khẩu mới 🔒';
      description = 'Tạo mật khẩu mới cho tài khoản của bạn. Mật khẩu mới cần dài tối thiểu 6 ký tự.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          description,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildStepContent() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPastel.withValues(alpha: 0.5),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          if (_currentStep == 0)
            AppTextField(
              controller: _emailController,
              label: 'Email tài khoản',
              hint: 'Nhập email của bạn',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              enabled: !_isLoading,
            )
          else if (_currentStep == 1)
            AppTextField(
              controller: _otpController,
              label: 'Mã OTP',
              hint: 'Nhập 6 chữ số',
              prefixIcon: Icons.pin_outlined,
              keyboardType: TextInputType.number,
              enabled: !_isLoading,
            )
          else ...[
            AppTextField(
              controller: _newPasswordController,
              label: 'Mật khẩu mới',
              hint: 'Tối thiểu 6 ký tự',
              prefixIcon: Icons.lock_outline,
              isPassword: true,
              enabled: !_isLoading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _confirmPasswordController,
              label: 'Xác nhận mật khẩu mới',
              hint: 'Nhập lại mật khẩu mới',
              prefixIcon: Icons.lock_outline,
              isPassword: true,
              enabled: !_isLoading,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildButton() {
    if (_currentStep == 0) {
      return AppPrimaryButton(
        label: 'Gửi mã OTP',
        isLoading: _isLoading,
        onPressed: _sendOtp,
      );
    } else if (_currentStep == 1) {
      return AppPrimaryButton(
        label: 'Xác nhận mã',
        isLoading: _isLoading,
        onPressed: _verifyOtp,
      );
    } else {
      return AppPrimaryButton(
        label: 'Xác nhận đổi mật khẩu',
        isLoading: _isLoading,
        onPressed: _resetPassword,
      );
    }
  }
}
