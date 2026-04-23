import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';
import 'package:makers/Screens/signin.dart';

class DashboardController extends GetxController {
  var stockData = <Map<String, dynamic>>[].obs;
  var isLoading = true.obs;
  final orderCount = (-1).obs; // -1 indicates loading
  final pendingCount = (-1).obs;
  final outForDeliveryCount = (-1).obs;
  final inProgressCount = (-1).obs;
  final acceptedCount = (-1).obs;
  DateTime? lastFetchedMonth;
  RxBool isRefreshing = false.obs;

  @override
  void onInit() {
    super.onInit();
    refreshDashboard();
    fetchOrderCounts();
    initFCM(FirebaseAuth.instance.currentUser!.uid);
    ever(orderCount, (_) {
      final now = DateTime.now();
      if (lastFetchedMonth == null ||
          now.month != lastFetchedMonth!.month ||
          now.year != lastFetchedMonth!.year) {
        fetchOrderCounts();
      }
    });
  }

  void initFCM(String uid) async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    // Request permission (especially important on iOS)
    NotificationSettings settings = await messaging.requestPermission();

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      String? token = await messaging.getToken();
      if (token != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).update({
          'fcmToken': token,
        });
        print("FCM Token saved: $token");
      }
    }
  }

  void fetchOrderCounts() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // 🔹 Fetch maker stats directly from users collection
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final data = userDoc.data() ?? {};

          orderCount.value = data['totalOrders'] ?? 0;
          pendingCount.value = data['pendingOrders'] ?? 0;
          outForDeliveryCount.value = data['sent out for deliveryOrders'] ?? 0;
          acceptedCount.value = data['acceptedOrders'] ?? 0;
          inProgressCount.value = data['deliveredOrders'] ?? 0;
        } else {
          // Defaults if no data found
          orderCount.value = 0;
          pendingCount.value = 0;
          outForDeliveryCount.value = 0;
          acceptedCount.value = 0;
          inProgressCount.value = 0;
        }

        isLoading.value = false;
      } else {
        // No logged-in user → reset counts
        orderCount.value = 0;
        pendingCount.value = 0;
        outForDeliveryCount.value = 0;
        acceptedCount.value = 0;
        inProgressCount.value = 0;
        isLoading.value = false;
      }
    } catch (e) {
      print('Error fetching order counts: $e');
      orderCount.value = 0;
      pendingCount.value = 0;
      outForDeliveryCount.value = 0;
      acceptedCount.value = 0;
      inProgressCount.value = 0;
      isLoading.value = false;
    }
  }

  
  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    Get.offAll(() => Signin());
  }

  Future<void> refreshDashboard() async {
    isRefreshing.value = true;
    try {
      fetchOrderCounts();

      // Simulate API call delay
      await Future.delayed(Duration(seconds: 1));
    } catch (e) {
      print('Error refreshing dashboard: $e');
    } finally {
      isRefreshing.value = false;
    }
  }
}
