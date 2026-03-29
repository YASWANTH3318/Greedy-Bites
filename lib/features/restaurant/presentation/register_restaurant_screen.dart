import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:greedy_bites/core/providers/core_providers.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/restaurant/data/models/restaurant.dart';
import 'package:greedy_bites/features/restaurant/presentation/providers/restaurant_provider.dart';
import 'package:greedy_bites/features/restaurant/presentation/map_picker_screen.dart';
import 'package:greedy_bites/core/services/geocoding_service.dart';

class RegisterRestaurantScreen extends ConsumerStatefulWidget {
  const RegisterRestaurantScreen({super.key});

  @override
  ConsumerState<RegisterRestaurantScreen> createState() =>
      _RegisterRestaurantScreenState();
}

class _RegisterRestaurantScreenState
    extends ConsumerState<RegisterRestaurantScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _pinCodeController = TextEditingController();

  // Bank Details
  final _bankNameController = TextEditingController();
  final _bankAccController = TextEditingController();
  final _bankIfscController = TextEditingController();
  final _bankUpiController = TextEditingController();

  LatLng? _selectedLocation;
  String? _mapAddress;
  bool _isGeocodingAddress = false;

  // Image Upload
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  String? _existingImageUrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill fields
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authState = ref.read(authControllerProvider);
      final user = authState.user;
      if (user != null) {
        _emailController.text = user.email ?? '';
        _nameController.text = authState.displayName ??
            user.email?.split('@').first.toUpperCase() ?? '';
      }

      // Pre-fill from existing restaurant data (edit mode)
      final existingRest = ref.read(restaurantControllerProvider).restaurant;
      if (existingRest != null) {
        _nameController.text = existingRest.name;
        _ownerNameController.text = existingRest.ownerName;
        _phoneController.text = existingRest.phone;
        _emailController.text = existingRest.email;
        _addressController.text = existingRest.address;
        _cityController.text = existingRest.city;
        _stateController.text = existingRest.state;
        _pinCodeController.text = existingRest.pinCode;
        _bankNameController.text = existingRest.bankAccountName ?? '';
        _bankAccController.text = existingRest.bankAccountNumber ?? '';
        _bankIfscController.text = existingRest.bankIfscCode ?? '';
        _bankUpiController.text = existingRest.bankUpiId ?? '';
        _existingImageUrl = existingRest.imageUrl;
        if (existingRest.latitude != null && existingRest.longitude != null) {
          _selectedLocation = LatLng(existingRest.latitude!, existingRest.longitude!);
        }
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ownerNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pinCodeController.dispose();
    _bankNameController.dispose();
    _bankAccController.dispose();
    _bankIfscController.dispose();
    _bankUpiController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error selecting image: $e')),
        );
      }
    }
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialLocation: _selectedLocation,
        ),
      ),
    );
    if (result != null) {
      await _processSelectedLocation(result);
    }
  }

  Future<void> _geocodeAddress() async {
    final addressStr =
        '${_addressController.text} ${_cityController.text} ${_stateController.text} ${_pinCodeController.text}'
            .replaceAll(',', '')
            .trim();

    if (addressStr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter an address first to find on map.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isGeocodingAddress = true);
    final coords = await GeocodingService.getCoordinatesFromAddress(addressStr);
    
    if (mounted) {
      setState(() => _isGeocodingAddress = false);

      if (coords != null) {
        // Open map focused on this location for confirmation
        final result = await Navigator.of(context).push<LatLng>(
          MaterialPageRoute(
            builder: (_) => MapPickerScreen(
              initialLocation: coords,
            ),
          ),
        );
        if (result != null) {
          await _processSelectedLocation(result);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Could not find this address. Try typing a more general location or use Pick on Map.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _processSelectedLocation(LatLng coords) async {
    setState(() {
      _selectedLocation = coords;
      _mapAddress = 'Fetching address details...';
    });

    final details =
        await GeocodingService.getAddressDetailsFromCoordinates(coords);
    if (details != null && mounted) {
      final addressData = details['address'] as Map<String, dynamic>? ?? {};

      setState(() {
        _mapAddress = details['display_name'] as String?;

        if (_mapAddress != null) {
          // Put the full readable address in the single address box
          _addressController.text = _mapAddress!;
        }

        final cityTown = addressData['city'] ??
            addressData['town'] ??
            addressData['county'] ??
            addressData['state_district'];
        if (cityTown != null) _cityController.text = cityTown;

        final state = addressData['state'];
        if (state != null) _stateController.text = state;

        final pincode = addressData['postcode'];
        if (pincode != null) _pinCodeController.text = pincode;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Address details automatically filled!'),
          backgroundColor: Color(0xFF27AE60),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    // If no location selected, try geocoding
    if (_selectedLocation == null) {
      await _geocodeAddress();
    }

    final user = ref.read(authControllerProvider).user;
    if (user == null) return;

    setState(() => _isSaving = true);

    String? uploadedImageUrl = _existingImageUrl;
    if (_selectedImage != null) {
      final storage = ref.read(storageServiceProvider);
      final url = await storage.uploadFile(
        file: _selectedImage!,
        bucketName: 'media',
        prefix: 'restaurant_profiles',
      );
      if (url != null) {
        uploadedImageUrl = url;
      }
    }

    final restaurant = Restaurant(
      ownerId: user.id,
      name: _nameController.text.trim(),
      ownerName: _ownerNameController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      address: _addressController.text.trim(),
      city: _cityController.text.trim(),
      state: _stateController.text.trim(),
      pinCode: _pinCodeController.text.trim(),
      latitude: _selectedLocation?.latitude,
      longitude: _selectedLocation?.longitude,
      bankAccountName: _bankNameController.text.trim().isNotEmpty
          ? _bankNameController.text.trim()
          : null,
      bankAccountNumber: _bankAccController.text.trim().isNotEmpty
          ? _bankAccController.text.trim()
          : null,
      bankIfscCode: _bankIfscController.text.trim().isNotEmpty
          ? _bankIfscController.text.trim()
          : null,
      bankUpiId: _bankUpiController.text.trim().isNotEmpty
          ? _bankUpiController.text.trim()
          : null,
      imageUrl: uploadedImageUrl,
    );

    final existingRest = ref.read(restaurantControllerProvider).restaurant;
    bool success;

    if (existingRest != null) {
      // Editing existing restaurant => require admin confirmation again
      success = await ref.read(restaurantControllerProvider.notifier).updateRestaurant(
        restaurant.toJson()..addAll({'status': 'pending'})
      );
    } else {
      success = await ref.read(restaurantControllerProvider.notifier).registerRestaurant(restaurant);
    }

    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Restaurant registered successfully!'),
            backgroundColor: Color(0xFF27AE60),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).pop();
      } else {
        final error = ref.read(restaurantControllerProvider).error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${error ?? "Registration failed"}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final restaurantState = ref.watch(restaurantControllerProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF8F0),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: theme.colorScheme.secondary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Register Restaurant',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.secondary,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome header
              Text(
                'Welcome to Greedy Bites!',
                style: GoogleFonts.outfit(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Please fill in your restaurant details to get started',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 28),

              // Restaurant Image
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.grey.shade300,
                        width: 1.5,
                      ),
                      image: _selectedImage != null
                          ? DecorationImage(
                              image: FileImage(_selectedImage!),
                              fit: BoxFit.cover,
                            )
                          : (_existingImageUrl != null && _existingImageUrl!.isNotEmpty)
                              ? DecorationImage(
                                  image: NetworkImage(_existingImageUrl!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                    ),
                    child: _selectedImage == null && 
                           (_existingImageUrl == null || _existingImageUrl!.isEmpty)
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo_rounded,
                                  color: Colors.grey.shade500, size: 36),
                              const SizedBox(height: 8),
                              Text(
                                'Add Restaurant Image',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Basic Information
              _SectionTitle(title: 'Basic Information'),
              const SizedBox(height: 12),
              _buildField(
                controller: _nameController,
                label: 'Restaurant Name*',
                icon: Icons.restaurant_rounded,
                validator: (v) =>
                    v == null || v.isEmpty ? 'Enter restaurant name' : null,
              ),
              const SizedBox(height: 12),
              _buildField(
                controller: _ownerNameController,
                label: 'Owner Name*',
                icon: Icons.person_rounded,
                validator: (v) =>
                    v == null || v.isEmpty ? 'Enter owner name' : null,
              ),
              const SizedBox(height: 24),

              // Contact Information
              _SectionTitle(title: 'Contact Information'),
              const SizedBox(height: 12),
              _buildField(
                controller: _phoneController,
                label: 'Phone Number*',
                icon: Icons.phone_rounded,
                keyboardType: TextInputType.phone,
                validator: (v) =>
                    v == null || v.isEmpty ? 'Enter phone number' : null,
              ),
              const SizedBox(height: 12),
              _buildField(
                controller: _emailController,
                label: 'Email Address*',
                icon: Icons.email_rounded,
                keyboardType: TextInputType.emailAddress,
                validator: (v) =>
                    v == null || v.isEmpty ? 'Enter email address' : null,
              ),
              const SizedBox(height: 24),

              // Restaurant Address
              _SectionTitle(title: 'Restaurant Address'),
              const SizedBox(height: 12),
              _buildField(
                controller: _addressController,
                label: 'Full Address*',
                icon: Icons.home_rounded,
                maxLines: 2,
                validator: (v) =>
                    v == null || v.isEmpty ? 'Enter address' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildField(
                      controller: _cityController,
                      label: 'City*',
                      icon: Icons.apartment_rounded,
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Enter city' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildField(
                      controller: _stateController,
                      label: 'State*',
                      icon: Icons.map_rounded,
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Enter state' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildField(
                controller: _pinCodeController,
                label: 'PIN Code*',
                icon: Icons.pin_drop_rounded,
                keyboardType: TextInputType.number,
                validator: (v) =>
                    v == null || v.isEmpty ? 'Enter PIN code' : null,
              ),
              const SizedBox(height: 20),

              // Location buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isGeocodingAddress ? null : _geocodeAddress,
                      icon: _isGeocodingAddress
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.search_rounded, size: 20),
                      label: Text(
                        'Find on Map',
                        style: GoogleFonts.outfit(fontSize: 13),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: BorderSide(color: theme.primaryColor),
                        foregroundColor: theme.primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickLocation,
                      icon: const Icon(Icons.map_rounded, size: 20),
                      label: Text(
                        'Pick on Map',
                        style: GoogleFonts.outfit(fontSize: 13),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: BorderSide(color: theme.primaryColor),
                        foregroundColor: theme.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),

              if (_selectedLocation != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F8EF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded,
                          color: Color(0xFF27AE60), size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Location Selected',
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF27AE60),
                              ),
                            ),
                            Text(
                              '${_selectedLocation!.latitude.toStringAsFixed(4)}, ${_selectedLocation!.longitude.toStringAsFixed(4)}',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            if (_mapAddress != null)
                              Text(
                                _mapAddress!,
                                style: GoogleFonts.outfit(
                                  fontSize: 11,
                                  color: Colors.grey.shade500,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 32),

              // ═══════════ BANK DETAILS ═══════════
              _SectionTitle(title: 'Bank / Payout Details'),
              const SizedBox(height: 6),
              Text(
                'Your earnings from table bookings will be deposited to this account.',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        color: Color(0xFFF39C12), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'For every ₹15 table fee per guest, ₹7 goes to your account and ₹8 goes to the platform. Pre-order food advance (10%) also goes to your account.',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: const Color(0xFF8B6914),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _buildField(
                controller: _bankNameController,
                label: 'Account Holder Name*',
                icon: Icons.person_outline_rounded,
                validator: (v) =>
                    v == null || v.isEmpty ? 'Enter account holder name' : null,
              ),
              const SizedBox(height: 12),
              _buildField(
                controller: _bankAccController,
                label: 'Bank Account Number*',
                icon: Icons.account_balance_rounded,
                keyboardType: TextInputType.number,
                validator: (v) =>
                    v == null || v.isEmpty ? 'Enter account number' : null,
              ),
              const SizedBox(height: 12),
              _buildField(
                controller: _bankIfscController,
                label: 'IFSC Code*',
                icon: Icons.code_rounded,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Enter IFSC code';
                  if (v.length != 11) return 'IFSC code must be 11 characters';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              _buildField(
                controller: _bankUpiController,
                label: 'UPI ID (Optional)',
                icon: Icons.alternate_email_rounded,
              ),
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: (restaurantState.isLoading || _isSaving) ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: (restaurantState.isLoading || _isSaving)
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          restaurantState.restaurant != null 
                              ? 'Update Restaurant' 
                              : 'Register Restaurant',
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      style: GoogleFonts.outfit(fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.outfit(
          fontSize: 14,
          color: Colors.grey.shade500,
        ),
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Theme.of(context).primaryColor,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.secondary,
      ),
    );
  }
}
