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

    if (authProvider.isUsingDemoFallback) {
      await _showChooseAccountDialog(context, authProvider);
      return;
    }

    final success = await authProvider.signInWithGoogle();
    if (!success && context.mounted && authProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authProvider.errorMessage!)),
      );
    }
  }

  Future<void> _showChooseAccountDialog(
    BuildContext context,
    AuthProvider authProvider,
  ) async {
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

    final selected = await showDialog<AppUserModel>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Choose An Account',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                ...sampleAccounts.map(
                  (account) => Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 20,
                          backgroundColor:
                              AppTheme.primaryBlue.withValues(alpha: 0.14),
                          child: Text(
                            account.displayName[0],
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                        ),
                        title: Text(
                          account.displayName,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          account.email,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        onTap: () => Navigator.of(dialogContext).pop(account),
                      ),
                      const Divider(height: 1),
                    ],
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.transparent,
                    child: Icon(
                      Icons.person_add_alt_1_outlined,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  title: const Text(
                    'Add Another Account',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  onTap: () => Navigator.of(dialogContext).pop(
                    const AppUserModel(
                      uid: 'acc-custom',
                      displayName: 'Total-X Guest',
                      email: 'guest@totalx.app',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Firebase platform config is not yet attached; selecting an '
                  'account signs in locally so you can test the full app flow.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected != null) {
      await authProvider.signInWithDemoAccount(selected);
    }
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
