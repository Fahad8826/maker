import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class OrderDetailController extends GetxController {
  final Map<String, dynamic> orderData;
  final String docId;
  final RxString currentStatus = ''.obs;
  final Rx<DateTime?> selectedDeliveryDate = Rx<DateTime?>(null);

  final RxMap<String, dynamic> productData = <String, dynamic>{}.obs;
  final RxMap<String, dynamic> nameData = <String, dynamic>{}.obs;
  final RxBool isProductLoading = true.obs;
  final RxBool productNotFound = false.obs;

  final RxBool isnameloading = true.obs;
  final RxBool isnamenotfound = false.obs;

  final List<String> statusOptions = [
    'pending',
    'accepted',
    'sent out for delivery',
    'delivered',
  ];

  OrderDetailController({required this.orderData, required this.docId}) {
    currentStatus.value = orderData['order_status'] ?? 'pending';

    if (orderData['deliveryDate'] != null) {
      selectedDeliveryDate.value = (orderData['deliveryDate'] as Timestamp?)
          ?.toDate();
    }

    fetchProductDetails();
    fetchsalesmenname();

    // Auto-check delivery status when controller is initialized
    _checkAndAutoUpdateDeliveryStatus();
  }

  Future<void> fetchsalesmenname() async {
    try {
      isnameloading.value = true;
      isnamenotfound.value = false;

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('uid', isEqualTo: orderData['salesmanID'])
          .limit(1)
          .get();
      if (snapshot.docs.isEmpty) {
        isnamenotfound.value = true;
      } else {
        nameData.value = snapshot.docs.first.data();
      }
    } catch (e) {
      isnamenotfound.value = true;
      debugPrint("Error fetching salesman name: $e");
    } finally {
      isnameloading.value = false;
    }
  }

  Future<void> fetchProductDetails() async {
    try {
      isProductLoading.value = true;
      productNotFound.value = false;

      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .where('id', isEqualTo: orderData['productID'])
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        productNotFound.value = true;
      } else {
        productData.value = snapshot.docs.first.data();
      }
    } catch (e) {
      productNotFound.value = true;
      debugPrint("Error fetching product: $e");
    } finally {
      isProductLoading.value = false;
    }
  }

  Future<void> updateOrderStatus(String newStatus) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final orderRef = firestore.collection('Orders').doc(docId);

      await firestore.runTransaction((transaction) async {
        // ✅ Read order first
        final orderSnap = await transaction.get(orderRef);
        if (!orderSnap.exists) throw Exception("Order not found");

        final data = orderSnap.data()!;
        final oldStatus = data['order_status'] as String? ?? 'pending';
        final makerId = data['makerId'];

        // ✅ Read maker before any write
        final makerRef = firestore.collection('users').doc(makerId);
        final makerSnap = await transaction.get(makerRef);

        // ✅ Update order fields
        Map<String, dynamic> updateData = {'order_status': newStatus};
        if (newStatus == 'sent out for delivery' &&
            selectedDeliveryDate.value != null) {
          updateData['deliveryDate'] = Timestamp.fromDate(
            selectedDeliveryDate.value!,
          );
        }
        transaction.update(orderRef, updateData);

        // ✅ Update maker counts
        if (makerSnap.exists && oldStatus != newStatus) {
          transaction.update(makerRef, {
            "${oldStatus}Orders": FieldValue.increment(-1),
            "${newStatus}Orders": FieldValue.increment(1),
          });
        }
      });

      currentStatus.value = newStatus;

      Get.snackbar(
        'Success',
        'Order status updated to ${getStatusText(newStatus)}',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );

      _checkAndAutoUpdateDeliveryStatus();
    } catch (e) {
      Get.snackbar(
        'Oops!',
        'Failed to update status: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> updateDeliveryDateWithTracking(DateTime newDate) async {
    final orderRef = FirebaseFirestore.instance.collection("Orders").doc(docId);

    final snapshot = await orderRef.get();
    if (!snapshot.exists) return;

    final data = snapshot.data()!;

    // ✅ Fetch the old deliveryDate BEFORE updating
    final oldDate = (data['deliveryDate'] as Timestamp?)?.toDate();

    // final now = DateTime.now();

    await orderRef.update({
      // set new delivery date
      'deliveryDate': Timestamp.fromDate(newDate),

      'isEdited': true,
      'dateChangeCount': FieldValue.increment(1),
    });

    // update local state
    selectedDeliveryDate.value = newDate;

    debugPrint(
      "Delivery date updated for $docId -> old:$oldDate -> new:$newDate",
    );
  }

  /// Called from UI when selecting a delivery date
  void setDeliveryDate(DateTime? date) {
    if (date == null) return;

    selectedDeliveryDate.value = date;
    updateDeliveryDateWithTracking(date);

    if (currentStatus.value == 'sent out for delivery') {
      updateOrderStatus('sent out for delivery');
    }
  }

  Future<void> _checkAndAutoUpdateDeliveryStatus() async {
    if (currentStatus.value == 'sent out for delivery' &&
        selectedDeliveryDate.value != null) {
      DateTime now = DateTime.now();
      DateTime deliveryDate = selectedDeliveryDate.value!;

      if (!deliveryDate.isAfter(now)) {
        final firestore = FirebaseFirestore.instance;
        final orderRef = firestore.collection('Orders').doc(docId);

        try {
          await firestore.runTransaction((transaction) async {
            final orderSnap = await transaction.get(orderRef);
            if (!orderSnap.exists) return;

            final data = orderSnap.data()!;
            final oldStatus = data['order_status'] as String? ?? 'pending';
            final makerId = data['makerId'];

            // ✅ Update order to delivered
            transaction.update(orderRef, {'order_status': 'delivered'});

            // ✅ Update maker counts
            final makerRef = firestore.collection('users').doc(makerId);
            transaction.update(makerRef, {
              "${oldStatus}Orders": FieldValue.increment(-1),
              "deliveredOrders": FieldValue.increment(1),
            });
          });

          currentStatus.value = 'delivered';

          Get.snackbar(
            'Info',
            'Order automatically marked as Delivered',
            backgroundColor: Colors.teal,
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
          );
        } catch (e) {
          debugPrint("Auto-update delivery error: $e");
        }
      }
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return Colors.green;
      case 'sent out for delivery':
        return Colors.blue;
      case 'delivered':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  IconData getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return Icons.check_circle_outline;
      case 'sent out for delivery':
        return Icons.local_shipping_outlined;
      case 'delivered':
        return Icons.done_all;
      default:
        return Icons.pending_outlined;
    }
  }

  String getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return 'Accepted';
      case 'sent out for delivery':
        return 'Out for Delivery';
      case 'delivered':
        return 'Delivered';
      default:
        return 'Pending';
    }
  }
}
