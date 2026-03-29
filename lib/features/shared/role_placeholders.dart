import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';

class CustomerHome extends ConsumerWidget {
  const CustomerHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Home'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () {
            ref.read(authControllerProvider.notifier).clearRole();
          },
        ),
      ),
      body: const Center(child: Text('Food Feed Implementation Next')),
    );
  }
}

class RestaurantDashboard extends ConsumerWidget {
  const RestaurantDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Restaurant Dashboard'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () {
             ref.read(authControllerProvider.notifier).clearRole();
          },
        ),
      ),
      body: const Center(child: Text('Orders & Menu Management Next')),
    );
  }
}

class BloggerDashboard extends ConsumerWidget {
  const BloggerDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Blogger Dashboard'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () {
             ref.read(authControllerProvider.notifier).clearRole();
          },
        ),
      ),
      body: const Center(child: Text('Reels & Reviews Implementation Next')),
    );
  }
}
