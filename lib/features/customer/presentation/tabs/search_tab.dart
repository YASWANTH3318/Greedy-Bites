import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/core/services/location_service.dart';
import 'package:greedy_bites/features/customer/presentation/providers/customer_provider.dart';
import 'package:greedy_bites/features/customer/presentation/restaurant_detail_screen.dart';
import 'package:greedy_bites/features/restaurant/data/models/restaurant.dart';

class CustomerSearchTab extends ConsumerStatefulWidget {
  const CustomerSearchTab({super.key});

  @override
  ConsumerState<CustomerSearchTab> createState() => _CustomerSearchTabState();
}

class _CustomerSearchTabState extends ConsumerState<CustomerSearchTab> {
  final _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _performSearch(String query) async {
    setState(() => _isSearching = true);
    await ref
        .read(customerControllerProvider.notifier)
        .searchRestaurants(query);
    setState(() => _isSearching = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customerState = ref.watch(customerControllerProvider);
    final results = customerState.searchResults;
    final query = customerState.searchQuery;

    return Column(
      children: [
        // Search Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              style: GoogleFonts.outfit(fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Search restaurants, cuisines...',
                hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400),
                prefixIcon: Icon(Icons.search_rounded,
                    color: Colors.grey.shade400),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear_rounded,
                            color: Colors.grey.shade400),
                        onPressed: () {
                          _searchController.clear();
                          ref
                              .read(customerControllerProvider.notifier)
                              .searchRestaurants('');
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
              ),
              onChanged: (value) {
                setState(() {});
                if (value.trim().length >= 2) {
                  _performSearch(value);
                }
              },
              onSubmitted: _performSearch,
            ),
          ),
        ),

        // Results
        Expanded(
          child: _isSearching
              ? const Center(child: CircularProgressIndicator())
              : query.isEmpty
                  ? _buildSuggestions(theme, customerState)
                  : results.isEmpty
                      ? _buildEmpty(theme, query)
                      : _buildResults(theme, results, customerState),
        ),
      ],
    );
  }

  Widget _buildSuggestions(ThemeData theme, CustomerState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Popular Searches',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              'Biryani',
              'Pizza',
              'Chinese',
              'North Indian',
              'South Indian',
              'Italian',
              'Fast Food',
              'Desserts',
            ]
                .map((s) => GestureDetector(
                      onTap: () {
                        _searchController.text = s;
                        _performSearch(s);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Text(
                          s,
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                      ),
                    ))
                .toList(),
          ),
          if (state.allRestaurants.isNotEmpty) ...[
            const SizedBox(height: 28),
            Text(
              'Browse All',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 12),
            ...state.allRestaurants.map((r) => _SearchResultCard(
                  restaurant: r,
                  distance: ref
                      .read(customerControllerProvider.notifier)
                      .getDistanceToRestaurant(r),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            RestaurantDetailScreen(restaurant: r),
                      ),
                    );
                  },
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildEmpty(ThemeData theme, String query) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded,
              size: 56, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            'No results for "$query"',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Try a different search',
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(
      ThemeData theme, List<Restaurant> results, CustomerState state) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final restaurant = results[index];
        return _SearchResultCard(
          restaurant: restaurant,
          distance: ref
              .read(customerControllerProvider.notifier)
              .getDistanceToRestaurant(restaurant),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    RestaurantDetailScreen(restaurant: restaurant),
              ),
            );
          },
        );
      },
    );
  }
}

class _SearchResultCard extends StatelessWidget {
  final Restaurant restaurant;
  final double? distance;
  final VoidCallback onTap;

  const _SearchResultCard({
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
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0E0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: restaurant.imageUrl != null &&
                      restaurant.imageUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(restaurant.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              Icon(Icons.restaurant_rounded,
                                  color: theme.primaryColor, size: 28)),
                    )
                  : Icon(Icons.restaurant_rounded,
                      color: theme.primaryColor, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    restaurant.name,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${restaurant.displayCuisine} • ${restaurant.city}',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.star_rounded,
                          size: 14, color: const Color(0xFFF39C12)),
                      const SizedBox(width: 3),
                      Text(
                        restaurant.rating > 0
                            ? restaurant.rating.toStringAsFixed(1)
                            : 'New',
                        style: GoogleFonts.outfit(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      if (distance != null) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.location_on_rounded,
                            size: 13, color: Colors.grey.shade400),
                        const SizedBox(width: 2),
                        Text(
                          LocationService.formatDistance(distance!),
                          style: GoogleFonts.outfit(
                              fontSize: 11, color: Colors.grey.shade500),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}
