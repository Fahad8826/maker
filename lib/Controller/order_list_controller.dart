import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class OrderListController extends GetxController {
  final String? statusFilter;
  final RxList<QueryDocumentSnapshot> orders = <QueryDocumentSnapshot>[].obs;
  final RxList<QueryDocumentSnapshot> filteredOrders =
      <QueryDocumentSnapshot>[].obs;
  final String currentId = FirebaseAuth.instance.currentUser!.uid;

  // Filter variables
  final RxString selectedStatus = ''.obs;
  final RxString selectedPriority = ''.obs;
  final Rxn<DateTimeRange> selectedDateRange = Rxn<DateTimeRange>();
  final RxString searchQuery = ''.obs;
  final RxString sortBy = 'createdAt'.obs;
  final RxBool sortDescending = true.obs;

  OrderListController({this.statusFilter});

  @override
  void onInit() {
    super.onInit();
    debugPrint('Current user ID: $currentId');
    // Set initial status filter from navigation
    if (statusFilter != null && statusFilter!.isNotEmpty) {
      selectedStatus.value = statusFilter!.toLowerCase();
    }
    bindStream();
    // Listen to changes in orders and filters
    ever(orders, (_) => applyFiltersWithSearch());
    ever(selectedStatus, (_) => applyFiltersWithSearch());
    ever(selectedDateRange, (_) => applyFiltersWithSearch());
    ever(searchQuery, (_) => applyFiltersWithSearch());
    ever(sortBy, (_) => applySorting());
    ever(sortDescending, (_) => applySorting());
  }

  void bindStream() {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('Orders')
        .where('makerId', isEqualTo: currentId)
        .where('cancel', isEqualTo: false)
        .orderBy('createdAt', descending: true);

    // Apply status filter to the Firestore query if provided
    if (selectedStatus.value.isNotEmpty) {
      query = query.where('order_status', isEqualTo: selectedStatus.value);
    }

    orders.bindStream(query.snapshots().map((snapshot) => snapshot.docs));
  }

  void applyFiltersWithSearch() {
    List<QueryDocumentSnapshot> filtered = List.from(orders);

    // Apply status filter (already handled in Firestore query for efficiency)
    // This is kept for consistency in case stream rebinds without status
    if (selectedStatus.value.isNotEmpty) {
      filtered = filtered.where((order) {
        final data = order.data() as Map<String, dynamic>;
        final status = data['order_status']?.toString().toLowerCase() ?? '';
        return status == selectedStatus.value.toLowerCase();
      }).toList();
    }

    // Apply date range filter
    if (selectedDateRange.value != null) {
      filtered = filtered.where((order) {
        final data = order.data() as Map<String, dynamic>;
        final createdAt = data['createdAt'] as Timestamp?;
        if (createdAt == null) return false;

        final orderDate = createdAt.toDate();
        final startDate = selectedDateRange.value!.start;
        final endDate = selectedDateRange.value!.end.add(
          const Duration(days: 1),
        );

        return orderDate.isAfter(startDate) && orderDate.isBefore(endDate);
      }).toList();
    }

    // Apply search filter
    if (searchQuery.value.isNotEmpty) {
      final query = searchQuery.value.toLowerCase();
      filtered = filtered.where((order) {
        final data = order.data() as Map<String, dynamic>;
        final orderId = (data['orderId'] ?? '').toString().toLowerCase();
        final name = (data['name'] ?? '').toString().toLowerCase();
        final phone = (data['phone1'] ?? '').toString().toLowerCase();
        final productId = (data['productID'] ?? '').toString().toLowerCase();
        final address = (data['address'] ?? '').toString().toLowerCase();
        final place = (data['place'] ?? '').toString().toLowerCase();

        return orderId.contains(query) ||
            name.contains(query) ||
            phone.contains(query) ||
            productId.contains(query) ||
            address.contains(query) ||
            place.contains(query);
      }).toList();
    }

    filteredOrders.value = filtered;
    applySorting();
  }

  void applySorting() {
    final sorted = List<QueryDocumentSnapshot>.from(filteredOrders);

    sorted.sort((a, b) {
      final dataA = a.data() as Map<String, dynamic>;
      final dataB = b.data() as Map<String, dynamic>;

      dynamic valueA, valueB; 

      switch (sortBy.value) {
        case 'createdAt':
          valueA = dataA['createdAt'] as Timestamp?;
          valueB = dataB['createdAt'] as Timestamp?;
          if (valueA == null || valueB == null) return 0;
          valueA = valueA.toDate();
          valueB = valueB.toDate();
          break;
        case 'orderId':
          valueA = dataA['orderId'] ?? '';
          valueB = dataB['orderId'] ?? '';
          break;
        default:
          return 0;
      }

      int comparison;
      if (valueA is DateTime && valueB is DateTime) {
        comparison = valueA.compareTo(valueB);
      } else {
        comparison = valueA.toString().toLowerCase().compareTo(
          valueB.toString().toLowerCase(),
        );
      }

      return sortDescending.value ? -comparison : comparison;
    });

    filteredOrders.value = sorted;
  }

  // Status filter methods
  void setStatusFilter(String status) {
    selectedStatus.value = status;
    bindStream(); // Rebind stream to apply status filter at Firestore level
  }

  void clearStatusFilter() {
    selectedStatus.value = '';
    bindStream();
  }

  void clearPriorityFilter() {
    selectedPriority.value = '';
  }

  // Date filter methods
  Future<void> selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: Get.context!,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: selectedDateRange.value,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.fromSeed(seedColor: Color(0xFF9B0062)),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      selectedDateRange.value = picked;
    }
  }

  void clearDateFilter() {
    selectedDateRange.value = null;
  }

  // Quick date filter methods
  void setTodayFilter() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    selectedDateRange.value = DateTimeRange(start: today, end: today);
  }

  void setThisWeekFilter() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));

    selectedDateRange.value = DateTimeRange(
      start: DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day),
      end: DateTime(endOfWeek.year, endOfWeek.month, endOfWeek.day),
    );
  }

  void setThisMonthFilter() {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0);

    selectedDateRange.value = DateTimeRange(
      start: startOfMonth,
      end: endOfMonth,
    );
  }

  void setSortBy(String field) {
    if (sortBy.value == field) {
      sortDescending.value = !sortDescending.value;
    } else {
      sortBy.value = field;
      sortDescending.value = true;
    }
    applySorting();
  }

  void setLast30DaysFilter() {
    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));

    selectedDateRange.value = DateTimeRange(
      start: DateTime(
        thirtyDaysAgo.year,
        thirtyDaysAgo.month,
        thirtyDaysAgo.day,
      ),
      end: DateTime(now.year, now.month, now.day),
    );
  }

  // Clear all filters
  void clearAllFilters() {
    selectedStatus.value = '';
    selectedPriority.value = '';
    selectedDateRange.value = null;
    bindStream();
  }

  // Search functionality
  void setSearchQuery(String query) {
    searchQuery.value = query;
  }

  // Refresh orders
  Future<void> refreshOrders() async {
    bindStream();
  }

  // Get overdue orders
  List<QueryDocumentSnapshot> get overdueOrders {
    final now = DateTime.now();
    return orders.where((order) {
      final data = order.data() as Map<String, dynamic>;
      final deliveryDate = data['deliveryDate'] as Timestamp?;
      final status = data['order_status']?.toString().toLowerCase() ?? '';
      return deliveryDate != null &&
          status != 'delivered' &&
          deliveryDate.toDate().isBefore(now);
    }).toList();
  }

  // Get urgent orders
  List<QueryDocumentSnapshot> get urgentOrders {
    final now = DateTime.now();
    final twoDaysFromNow = now.add(const Duration(days: 2));
    return orders.where((order) {
      final data = order.data() as Map<String, dynamic>;
      final deliveryDate = data['deliveryDate'] as Timestamp?;
      final status = data['order_status']?.toString().toLowerCase() ?? '';
      return deliveryDate != null &&
          status != 'delivered' &&
          deliveryDate.toDate().isAfter(now) &&
          deliveryDate.toDate().isBefore(twoDaysFromNow);
    }).toList();
  }

  // Helper methods
  String getDateRangeText() {
    if (selectedDateRange.value == null) return '';
    final formatter = DateFormat('MMM d, y');
    final start = formatter.format(selectedDateRange.value!.start);
    final end = formatter.format(selectedDateRange.value!.end);
    return start == end ? start : '$start - $end';
  }

  int get activeFilterCount {
    int count = 0;
    if (selectedStatus.value.isNotEmpty) count++;
    if (selectedPriority.value.isNotEmpty) count++;
    if (selectedDateRange.value != null) count++;
    return count;
  }

  Map<String, int> get orderStatusCounts {
    final counts = <String, int>{};
    for (final order in orders) {
      final data = order.data() as Map<String, dynamic>;
      final status =
          data['order_status']?.toString().toLowerCase() ?? 'pending';
      counts[status] = (counts[status] ?? 0) + 1;
    }
    return counts;
  }

  Map<String, int> get priorityCounts {
    final counts = <String, int>{};
    for (final order in orders) {
      final data = order.data() as Map<String, dynamic>;
      final priority = data['status']?.toString() ?? 'MEDIUM';
      counts[priority] = (counts[priority] ?? 0) + 1;
    }
    return counts;
  }
}
