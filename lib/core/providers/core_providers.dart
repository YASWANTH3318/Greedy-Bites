import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greedy_bites/core/services/storage_service.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  return StorageService(supabase);
});
