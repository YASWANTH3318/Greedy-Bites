import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:greedy_bites/core/constants/env.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  String? _selectedRole;

  bool get _isAdmin {
    final user = ref.read(authControllerProvider).user;
    return user?.email?.toLowerCase() == Env.adminEmail.toLowerCase();
  }

  Future<void> _handleContinue() async {
    if (_selectedRole == null) return;

    // Admin role guard — extra safety
    if (_selectedRole == 'admin' && !_isAdmin) {
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Access denied. You are not authorized as admin.'),
            backgroundColor: Colors.red.shade400,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    print('[ROLE_SELECTION] Setting role to: $_selectedRole');
    final authController = ref.read(authControllerProvider.notifier);
    await authController.setRole(_selectedRole!);

    if (mounted) {
      final authState = ref.read(authControllerProvider);
      print('[ROLE_SELECTION] After setRole: role=${authState.role}, error=${authState.error}');
      if (authState.error != null) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error setting role: ${authState.error}'),
            backgroundColor: Colors.red.shade400,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;
    final isAdminUser = _isAdmin;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.colorScheme.onSurface),
          onPressed: () {
            // Sign out — everyone goes back to login
            ref.read(authControllerProvider.notifier).signOut();
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Text(
                'Choose Your Role',
                style: GoogleFonts.outfit(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.secondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                isAdminUser
                    ? 'Welcome Admin! Select any role to continue.'
                    : 'How will you use Greedy Bites today?',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),

              if (!isAdminUser) ...[
                const SizedBox(height: 4),
                Text(
                  '⚠ Your role will be locked after selection',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: Colors.orange.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: 32),

              _buildRoleCard(
                title: 'Customer',
                description: 'Order food, browse blogs, and enjoy meals.',
                icon: Icons.fastfood_rounded,
                value: 'customer',
                theme: theme,
              ),
              const SizedBox(height: 16),

              _buildRoleCard(
                title: 'Food Blogger',
                description: 'Post reels, share reviews, and earn.',
                icon: Icons.camera_alt_rounded,
                value: 'blogger',
                theme: theme,
              ),
              const SizedBox(height: 16),

              _buildRoleCard(
                title: 'Restaurant Owner',
                description: 'Manage your menu, orders, and business.',
                icon: Icons.store_rounded,
                value: 'restaurant_owner',
                theme: theme,
              ),

              // Admin card — only visible if logged in as admin email
              if (isAdminUser) ...[
                const SizedBox(height: 16),
                _buildRoleCard(
                  title: 'Admin',
                  description: 'Review and manage restaurant registrations.',
                  icon: Icons.admin_panel_settings_rounded,
                  value: 'admin',
                  theme: theme,
                ),
              ],

              const Spacer(),

              ElevatedButton(
                onPressed: _selectedRole != null && !isLoading
                    ? _handleContinue
                    : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  backgroundColor: theme.primaryColor,
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Continue',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required String title,
    required String description,
    required IconData icon,
    required String value,
    required ThemeData theme,
  }) {
    final isSelected = _selectedRole == value;

    return GestureDetector(
      onTap: () => setState(() => _selectedRole = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? theme.primaryColor.withOpacity(0.1) : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? theme.primaryColor : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected ? theme.primaryColor : Colors.grey.shade200,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : Colors.grey.shade600,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: theme.primaryColor),
          ],
        ),
      ),
    );
  }
}
