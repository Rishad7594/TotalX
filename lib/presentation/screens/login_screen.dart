import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/app_user_model.dart';
import '../providers/auth_provider.dart';
import '../widgets/google_logo_icon.dart';

/// Login screen featuring the Total-X branding, illustration asset,
/// and Google Sign-In action.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  Future<void> _handleGoogleSignIn(BuildContext context) async {
    final authProvider = context.read<AuthProvider>();
    authProvider.clearError();

    final selected = await _showChooseAccountDialog(context);
    if (selected == null || !context.mounted) return;

    if (authProvider.isUsingDemoFallback) {
      await authProvider.signInWithDemoAccount(selected);
      return;
    }

    final success = await authProvider.signInWithGoogle();
    if (!success && context.mounted && authProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authProvider.errorMessage!)),
      );
    }
  }

  Future<AppUserModel?> _showChooseAccountDialog(BuildContext context) {
    const sampleAccounts = [
      AppUserModel(
        uid: 'acc-1',
        displayName: 'Jaseel Rahman',
        email: 'jaseel.rahman@gmail.com',
      ),
      AppUserModel(
        uid: 'acc-2',
        displayName: 'Anshaf MK',
        email: 'anshaf.mk@gmail.com',
      ),
      AppUserModel(
        uid: 'acc-3',
        displayName: 'Sidhu Ramu',
        email: 'sidhu.ramu@gmail.com',
      ),
    ];

    return showDialog<AppUserModel>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          backgroundColor: Colors.white,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Choose An Account',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w400,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 22),
                ...sampleAccounts.map(
                  (account) => Column(
                    children: [
                      ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 4),
                        leading: CircleAvatar(
                          radius: 22,
                          backgroundColor:
                              AppTheme.primaryBlue.withValues(alpha: 0.14),
                          child: Text(
                            account.displayName[0],
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                        ),
                        title: Text(
                          account.displayName,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w400,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          account.email,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        onTap: () => Navigator.of(dialogContext).pop(account),
                      ),
                      const Divider(color: Color(0xFFE5E5E5), height: 1),
                    ],
                  ),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.textPrimary,
                        width: 1.4,
                      ),
                    ),
                    child: const Icon(
                      Icons.person_add_alt_outlined,
                      size: 20,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  title: const Text(
                    'Add Another Account',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  onTap: () => Navigator.of(dialogContext).pop(
                    const AppUserModel(
                      uid: 'acc-custom',
                      displayName: 'Total-X User',
                      email: 'user@totalx.app',
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'By continuing, you will be redirected to Google Sign-In '
                  'to authenticate securely with your Firebase account.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AuthProvider, bool>((p) => p.isLoading);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              const Text(
                'Login or create an Account',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary,
                ),
              ),
              const Spacer(),
              const Text(
                'Welcome',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  color: AppTheme.brandBlue,
                ),
              ),
              const Text(
                AppConstants.appName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  letterSpacing: 1.1,
                  color: AppTheme.brandBlue,
                ),
              ),
              const SizedBox(height: 24),
              Image.asset(
                AppConstants.loginIllustrationAsset,
                height: 240,
                fit: BoxFit.contain,
              ),
              const Spacer(),
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed:
                      isLoading ? null : () => _handleGoogleSignIn(context),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppTheme.borderLight),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            GoogleLogoIcon(size: 22),
                            SizedBox(width: 12),
                            Text(
                              'Continue With Google',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 16),
              RichText(
                textAlign: TextAlign.center,
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                  children: [
                    TextSpan(text: "By Continuing, I agree to TotalX's "),
                    TextSpan(
                      text: 'Terms and condition',
                      style: TextStyle(color: AppTheme.primaryBlue),
                    ),
                    TextSpan(text: ' & '),
                    TextSpan(
                      text: 'privacy policy',
                      style: TextStyle(color: AppTheme.primaryBlue),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
