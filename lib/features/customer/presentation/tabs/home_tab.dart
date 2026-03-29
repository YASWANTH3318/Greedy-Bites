import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/core/services/location_service.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/customer/presentation/providers/customer_provider.dart';
import 'package:greedy_bites/features/customer/presentation/restaurant_detail_screen.dart';
import 'package:greedy_bites/features/restaurant/data/models/restaurant.dart';

class CustomerHomeTab extends ConsumerStatefulWidget {
  const CustomerHomeTab({super.key});

  @override
  ConsumerState<CustomerHomeTab> createState() => _CustomerHomeTabState();
}

class _CustomerHomeTabState extends ConsumerState<CustomerHomeTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(customerControllerProvider.notifier).loadRestaurants();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final customerState = ref.watch(customerControllerProvider);
    final userName = authState.displayName ??
        authState.user?.email?.split('@').first.toUpperCase() ?? 'GUEST';

    if (customerState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(customerControllerProvider.notifier).loadRestaurants();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Greeting ───
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Text(
                'Hello, $userName! 👋',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.secondary,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ─── Location Status ───
            if (!customerState.locationEnabled)
              _LocationBanner(
                onEnable: () async {
                  await ref
                      .read(customerControllerProvider.notifier)
                      .refreshLocation();
                },
              ),

            // ─── Categories ───
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Categories',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.secondary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _CategoriesRow(
              selectedCategory: customerState.selectedCategory,
              onSelect: (cat) {
                ref.read(customerControllerProvider.notifier).setCategory(cat);
              },
            ),
            const SizedBox(height: 24),

            // ─── Featured Restaurants ───
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Featured Restaurants',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {},
                    child: Text(
                      'See All',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _buildFeaturedList(customerState, theme),
            const SizedBox(height: 24),

            // ─── Popular Near You ───
            if (customerState.locationEnabled &&
                customerState.nearbyRestaurants.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Popular Near You',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ...customerState.nearbyRestaurants.take(10).map(
                    (restaurant) => _NearbyRestaurantCard(
                      restaurant: restaurant,
                      distance: ref
                          .read(customerControllerProvider.notifier)
                          .getDistanceToRestaurant(restaurant),
                      onTap: () => _openRestaurant(restaurant),
                    ),
                  ),
            ] else if (customerState.allRestaurants.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'All Restaurants',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ...customerState.allRestaurants.take(10).map(
                    (restaurant) => _NearbyRestaurantCard(
                      restaurant: restaurant,
                      distance: null,
                      onTap: () => _openRestaurant(restaurant),
                    ),
                  ),
            ],

            // ─── Empty State ───
            if (customerState.allRestaurants.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.restaurant_rounded,
                          size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text(
                        'No restaurants available yet',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Restaurants will appear here once\nowners register and admin approves them',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: Colors.grey.shade400,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturedList(CustomerState customerState, ThemeData theme) {
    final restaurants = customerState.featuredRestaurants;
    if (restaurants.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          height: 180,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Text(
              'No featured restaurants yet',
              style: GoogleFonts.outfit(color: Colors.grey.shade400),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: restaurants.length,
        itemBuilder: (context, index) {
          final restaurant = restaurants[index];
          return _FeaturedCard(
            restaurant: restaurant,
            distance: ref
                .read(customerControllerProvider.notifier)
                .getDistanceToRestaurant(restaurant),
            onTap: () => _openRestaurant(restaurant),
          );
        },
      ),
    );
  }

  void _openRestaurant(Restaurant restaurant) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RestaurantDetailScreen(restaurant: restaurant),
      ),
    );
  }
}

// ─── Location Banner ───
class _LocationBanner extends StatelessWidget {
  final VoidCallback onEnable;
  const _LocationBanner({required this.onEnable});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: GestureDetector(
        onTap: onEnable,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.primaryColor.withValues(alpha: 0.1),
                const Color(0xFFFFF0E0),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: theme.primaryColor.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.primaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.location_on_rounded,
                    color: theme.primaryColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enable Location',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                    Text(
                      'Find restaurants within 30km near you',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: theme.primaryColor),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Categories Row ───
class _CategoriesRow extends StatelessWidget {
  final String? selectedCategory;
  final void Function(String?) onSelect;

  const _CategoriesRow({
    required this.selectedCategory,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _CategoryChip(
            icon: '🌿',
            label: 'Veg',
            isSelected: selectedCategory == 'veg',
            color: const Color(0xFF27AE60),
            onTap: () =>
                onSelect(selectedCategory == 'veg' ? null : 'veg'),
          ),
          const SizedBox(width: 12),
          _CategoryChip(
            icon: '🍗',
            label: 'Non-Veg',
            isSelected: selectedCategory == 'non-veg',
            color: const Color(0xFFE74C3C),
            onTap: () =>
                onSelect(selectedCategory == 'non-veg' ? null : 'non-veg'),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String icon;
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.12)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            if (!isSelected)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? color
                    : Theme.of(context).colorScheme.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Featured Restaurant Card ───
class _FeaturedCard extends StatelessWidget {
  final Restaurant restaurant;
  final double? distance;
  final VoidCallback onTap;

  const _FeaturedCard({
    required this.restaurant,
    this.distance,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 200,
        margin: const EdgeInsets.only(right: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image area
            Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.primaryColor.withValues(alpha: 0.2),
                    const Color(0xFFFFF0E0),
                    const Color(0xFFFFE8D0),
                  ],
                ),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(18)),
              ),
              child: Stack(
                children: [
                  if (restaurant.imageUrl != null &&
                      restaurant.imageUrl!.isNotEmpty)
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18)),
                      child: Image.network(
                        restaurant.imageUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 120,
                        errorBuilder: (_, __, ___) =>
                            _buildPlaceholderImage(theme),
                      ),
                    )
                  else
                    _buildPlaceholderImage(theme),
                ],
              ),
            ),
            // Info
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    restaurant.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    restaurant.displayCuisine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.star_rounded,
                          size: 16, color: const Color(0xFFF39C12)),
                      const SizedBox(width: 3),
                      Text(
                        restaurant.rating > 0
                            ? restaurant.rating.toStringAsFixed(1)
                            : 'New',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.access_time_rounded,
                          size: 14, color: Colors.grey.shade400),
                      const SizedBox(width: 3),
                      Text(
                        restaurant.deliveryTime,
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderImage(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.restaurant_rounded,
              size: 36, color: theme.primaryColor.withValues(alpha: 0.5)),
          const SizedBox(height: 4),
          Text(
            restaurant.name.length > 15
                ? '${restaurant.name.substring(0, 15)}...'
                : restaurant.name,
            style: GoogleFonts.outfit(
              fontSize: 11,
              color: theme.primaryColor.withValues(alpha: 0.6),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Nearby Restaurant Card ───
class _NearbyRestaurantCard extends StatelessWidget {
  final Restaurant restaurant;
  final double? distance;
  final VoidCallback onTap;

  const _NearbyRestaurantCard({
    required this.restaurant,
    this.distance,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Image
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.primaryColor.withValues(alpha: 0.15),
                    const Color(0xFFFFF0E0),
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: restaurant.imageUrl != null &&
                      restaurant.imageUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        restaurant.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Icon(Icons.restaurant_rounded,
                              size: 32,
                              color: theme.primaryColor
                                  .withValues(alpha: 0.5)),
                        ),
                      ),
                    )
                  : Center(
                      child: Icon(Icons.restaurant_rounded,
                          size: 32,
                          color:
                              theme.primaryColor.withValues(alpha: 0.5)),
                    ),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    restaurant.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    restaurant.displayCuisine,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.star_rounded,
                          size: 16, color: const Color(0xFFF39C12)),
                      const SizedBox(width: 3),
                      Text(
                        restaurant.rating > 0
                            ? restaurant.rating.toStringAsFixed(1)
                            : 'New',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (distance != null) ...[
                        const SizedBox(width: 10),
                        Icon(Icons.location_on_rounded,
                            size: 14, color: Colors.grey.shade400),
                        const SizedBox(width: 3),
                        Text(
                          LocationService.formatDistance(distance!),
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (restaurant.tags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: restaurant.tags.take(3).map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF8F0),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: Colors.grey.shade200),
                          ),
                          child: Text(
                            tag,
                            style: GoogleFonts.outfit(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: theme.colorScheme.secondary,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}
