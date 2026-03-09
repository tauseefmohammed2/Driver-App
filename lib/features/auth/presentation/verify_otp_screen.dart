import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../driver/presentation/driver_home_screen.dart';
import '../../parent/presentation/parent_home_screen.dart';
import '../data/auth_providers.dart';
import '../data/auth_repository.dart';
import '../domain/app_user.dart';
import 'widgets/otp_input.dart';

/// Sign-in OTP verification page. Expects route query params: [phone], [role] (parent|driver).
class VerifyOtpScreen extends ConsumerStatefulWidget {
  const VerifyOtpScreen({
    super.key,
    required this.phone,
    required this.role,
  });

  final String phone;
  final UserRole role;

  static const routeName = 'verifyOtp';

  @override
  ConsumerState<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends ConsumerState<VerifyOtpScreen> {
  String _otp = '';
  bool _isVerifying = false;
  String? _error;

  AuthRepository get _repo => widget.role == UserRole.parent
      ? ref.read(authRepositoryProvider)
      : ref.read(driverAuthRepositoryProvider);

  void _verify() {
    if (_otp.length != 6) return;
    setState(() {
      _isVerifying = true;
      _error = null;
    });
    final email = widget.role == UserRole.parent
        ? '${widget.phone}@parent.tracker'
        : '${widget.phone}@driver.tracker';
    _repo.signIn(email: email, password: _otp, role: widget.role).then((user) {
      if (!mounted) return;
      if (user != null) {
        if (widget.role == UserRole.parent) {
          context.goNamed(ParentHomeScreen.routeName);
        } else {
          context.goNamed(DriverHomeScreen.routeName);
        }
      } else {
        setState(() {
          _error = 'Invalid or expired code. Try again.';
          _isVerifying = false;
        });
      }
    }).catchError((_) {
      if (mounted) {
        setState(() {
          _error = 'Something went wrong. Please try again.';
          _isVerifying = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isParent = widget.role == UserRole.parent;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Enter code'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.goNamed(
            isParent ? 'parentAuth' : 'driverAuth',
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  Icons.sms_outlined,
                  size: 48,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'Code sent to',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                widget.phone,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),
              OtpInput(
                length: 6,
                onChanged: (code) => setState(() => _otp = code),
                onComplete: (code) {
                  setState(() => _otp = code);
                  _verify();
                },
                autofocus: true,
              ),
              const SizedBox(height: 28),
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: colorScheme.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: colorScheme.error,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 20),
              ],
              FilledButton(
                onPressed: (_otp.length == 6 && !_isVerifying) ? _verify : null,
                child: _isVerifying
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Verify'),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _isVerifying
                    ? null
                    : () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Code re-sent (demo: any 6 digits)'),
                          ),
                        );
                      },
                child: const Text('Resend code'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
