import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/restaurant/data/models/business_hours.dart';
import 'package:greedy_bites/features/restaurant/presentation/providers/menu_provider.dart';
import 'package:greedy_bites/features/restaurant/presentation/providers/restaurant_provider.dart';

class BusinessHoursScreen extends ConsumerStatefulWidget {
  const BusinessHoursScreen({super.key});

  @override
  ConsumerState<BusinessHoursScreen> createState() =>
      _BusinessHoursScreenState();
}

class _BusinessHoursScreenState extends ConsumerState<BusinessHoursScreen> {
  List<BusinessHours> _hours = [];
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadHours();
  }

  Future<void> _loadHours() async {
    final restaurant = ref.read(restaurantControllerProvider).restaurant;
    if (restaurant?.id != null) {
      await ref
          .read(businessHoursControllerProvider.notifier)
          .loadHours(restaurant!.id!);
      final state = ref.read(businessHoursControllerProvider);
      setState(() {
        _hours = List.from(state.hours);
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final success = await ref
        .read(businessHoursControllerProvider.notifier)
        .saveHours(_hours);
    setState(() => _isSaving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              success ? 'Business hours saved!' : 'Failed to save hours'),
          backgroundColor: success ? const Color(0xFF27AE60) : Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (success) Navigator.pop(context);
    }
  }

  Future<void> _pickTime(int index, bool isOpen) async {
    final h = _hours[index];
    final parts = (isOpen ? h.openTime : h.closeTime).split(':');
    final initial = TimeOfDay(
        hour: int.parse(parts[0]), minute: int.parse(parts[1]));

    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );

    if (picked != null) {
      final timeStr =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() {
        _hours[index] = BusinessHours(
          id: h.id,
          restaurantId: h.restaurantId,
          dayOfWeek: h.dayOfWeek,
          openTime: isOpen ? timeStr : h.openTime,
          closeTime: isOpen ? h.closeTime : timeStr,
          isClosed: h.isClosed,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF8F0),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              color: theme.colorScheme.secondary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Business Hours',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.secondary,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _hours.length,
                    itemBuilder: (context, index) {
                      final h = _hours[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 90,
                              child: Text(
                                BusinessHours.dayName(h.dayOfWeek),
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: h.isClosed
                                      ? Colors.grey.shade400
                                      : theme.colorScheme.secondary,
                                ),
                              ),
                            ),
                            Expanded(
                              child: h.isClosed
                                  ? Text(
                                      'Closed',
                                      style: GoogleFonts.outfit(
                                        fontSize: 13,
                                        color: Colors.red.shade300,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    )
                                  : Row(
                                      children: [
                                        GestureDetector(
                                          onTap: () =>
                                              _pickTime(index, true),
                                          child: Container(
                                            padding:
                                                const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 6),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFFF0E0),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              h.openTime,
                                              style: GoogleFonts.outfit(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: theme.primaryColor,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 8),
                                          child: Text('—',
                                              style: TextStyle(
                                                  color: Colors
                                                      .grey.shade400)),
                                        ),
                                        GestureDetector(
                                          onTap: () =>
                                              _pickTime(index, false),
                                          child: Container(
                                            padding:
                                                const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 6),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFFF0E0),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              h.closeTime,
                                              style: GoogleFonts.outfit(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: theme.primaryColor,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                            Switch(
                              value: !h.isClosed,
                              activeColor: theme.primaryColor,
                              onChanged: (v) {
                                setState(() {
                                  _hours[index] = BusinessHours(
                                    id: h.id,
                                    restaurantId: h.restaurantId,
                                    dayOfWeek: h.dayOfWeek,
                                    openTime: h.openTime,
                                    closeTime: h.closeTime,
                                    isClosed: !v,
                                  );
                                });
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      20, 0, 20, MediaQuery.of(context).padding.bottom + 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20, width: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : Text('Save Hours',
                              style: GoogleFonts.outfit(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
