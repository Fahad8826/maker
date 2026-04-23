import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:makers/Controller/individual_details_controller.dart';
import 'package:intl/intl.dart';

class OrderDetailPage extends StatelessWidget {
  final Map<String, dynamic> orderData;
  final String docId;

  const OrderDetailPage({
    super.key,
    required this.orderData,
    required this.docId,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(
      OrderDetailController(orderData: orderData, docId: docId),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Order #${orderData['orderId'] ?? 'N/A'}',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Color(0xFF9B0062).withOpacity(1),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusSection(controller, context),
            const SizedBox(height: 24),
            _buildOrderSummaryCard(controller),
            const SizedBox(height: 24),
            _buildCustomerInfoSection(),
            const SizedBox(height: 24),
            _buildAddressSection(),
            const SizedBox(height: 24),
            _buildRemarksSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusSection(
    OrderDetailController controller,
    BuildContext context,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Status',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 16),
          Obx(
            () => Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE2E8F0)),
                borderRadius: BorderRadius.circular(12),
                color: const Color(0xFFF8FAFC),
              ),
              child: DropdownButtonFormField<String>(
                value:
                    controller.statusOptions.contains(
                      controller.currentStatus.value,
                    )
                    ? controller.currentStatus.value
                    : controller
                          .statusOptions
                          .first, // Fallback to first option if invalid
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                items: controller.statusOptions.map((String status) {
                  return DropdownMenuItem<String>(
                    value: status,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: controller
                                .getStatusColor(status)
                                .withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            controller.getStatusIcon(status),
                            size: 16,
                            color: controller.getStatusColor(status),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          controller.getStatusText(status),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (String? newValue) async {
                  if (newValue != null &&
                      newValue != controller.currentStatus.value) {
                    if (newValue == 'delivered') {
                      bool? confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Confirm Delivery'),
                          content: const Text(
                            'Are you sure you want to mark this order as delivered?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: const Text('Confirm'),
                            ),
                          ],
                        ),
                      );

                      if (confirm != true) {
                        return; // Retain previous value
                      }
                    }

                    if (newValue == 'sent out for delivery') {
                      DateTime? pickedDate = await showDatePicker(
                        context: context,
                        initialDate:
                            controller.selectedDeliveryDate.value ??
                            DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 30)),
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: Color(0xFF3B82F6),
                                onPrimary: Colors.white,
                                surface: Colors.white,
                                onSurface: Color(0xFF1E293B),
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );

                      if (pickedDate == null) {
                        return; // Retain previous value
                      }

                      controller.setDeliveryDate(pickedDate);
                      await controller.updateOrderStatus(newValue);
                    } else {
                      controller.setDeliveryDate(null);
                      await controller.updateOrderStatus(newValue);
                    }
                  }
                },
              ),
            ),
          ),
          Obx(
            () =>
                controller.selectedDeliveryDate.value != null &&
                    [
                      'pending',
                      'accepted',
                      'sent out for delivery',
                    ].contains(controller.currentStatus.value)
                ? Container(
                    margin: const EdgeInsets.only(top: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBAE6FD)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.schedule,
                            size: 20,
                            color: Color(0xFF3B82F6),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Delivery Date',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('dd MMM yyyy').format(
                                  controller.selectedDeliveryDate.value!,
                                ),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          onPressed:
                              controller.currentStatus.value ==
                                  'sent out for delivery'
                              ? () async {
                                  DateTime? pickedDate = await showDatePicker(
                                    context: context,
                                    initialDate:
                                        controller.selectedDeliveryDate.value ??
                                        DateTime.now(),
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime.now().add(
                                      const Duration(days: 30),
                                    ),
                                    builder: (context, child) {
                                      return Theme(
                                        data: Theme.of(context).copyWith(
                                          colorScheme: const ColorScheme.light(
                                            primary: Color(0xFF3B82F6),
                                            onPrimary: Colors.white,
                                            surface: Colors.white,
                                            onSurface: Color(0xFF1E293B),
                                          ),
                                        ),
                                        child: child!,
                                      );
                                    },
                                  );
                                  if (pickedDate != null) {
                                    controller.setDeliveryDate(pickedDate);
                                    await controller.updateOrderStatus(
                                      'sent out for delivery',
                                    );
                                  }
                                }
                              : null,
                          icon: Icon(
                            Icons.edit,
                            size: 16,
                            color:
                                controller.currentStatus.value ==
                                    'sent out for delivery'
                                ? const Color(0xFF3B82F6)
                                : Colors.grey,
                          ),
                          label: Text(
                            'Edit',
                            style: TextStyle(
                              color:
                                  controller.currentStatus.value ==
                                      'sent out for delivery'
                                  ? const Color(0xFF3B82F6)
                                  : Colors.grey,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummaryCard(OrderDetailController controller) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: Colors.white),
              child: const Text(
                'Order Summary',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),

            // Product Section
            Padding(
              padding: const EdgeInsets.all(20),
              child: Obx(() {
                if (controller.isProductLoading.value) {
                  return _buildLoadingState();
                }
                if (controller.productNotFound.value) {
                  return _buildErrorState();
                }
                return _buildProductInfo(controller);
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return SizedBox(
      height: 120,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF3B82F6)),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading product details...',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade600, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Product Not Found',
                  style: TextStyle(
                    color: Color(0xFFDC2626),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Unable to load product information.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductInfo(OrderDetailController controller) {
    final product = controller.productData;
    final imageUrl = product['imageUrl'] ?? '';
    final productName = product['name'] ?? 'Unknown Product';
    final productId = controller.orderData['productID'];
    final quantity = controller.orderData['nos'];
    final name = controller.nameData['name'] ?? 'Unknown Salesman';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Product Card
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            GestureDetector(
              onTap: () =>
                  _showFullScreenImage(Get.context!, imageUrl, productName),
              child: Hero(
                tag: 'product_image_$productId',
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey.shade100,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.blue.shade400,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.image_not_supported_outlined,
                              color: Colors.grey.shade400,
                              size: 36,
                            ),
                          )
                        : Icon(
                            Icons.inventory_2_outlined,
                            color: Colors.grey.shade400,
                            size: 36,
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Product Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    productName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: Color(0xFF1E293B),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(label: 'ID', value: productId.toString()),
                  const SizedBox(height: 8),
                  _buildInfoRow(
                    label: 'Quantity',
                    value: quantity.toString(),
                    highlightValue: true,
                  ),
                  const SizedBox(height: 8),
                  _buildInfoRow(label: 'Salesman', value: name.toString()),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Info Tip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: Colors.blue.shade600),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tap product image to enlarge',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.blue.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow({
    required String label,
    required String value,
    bool highlightValue = false,
  }) {
    return Row(
      children: [
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: highlightValue ? FontWeight.w600 : FontWeight.w500,
              color: highlightValue
                  ? Colors.blue.shade600
                  : Colors.grey.shade700,
            ),
          ),
        ),
      ],
    );
  }

  // Widget _buildOrderSummaryCard(OrderDetailController controller) {
  //   return Container(
  //     margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
  //     decoration: BoxDecoration(
  //       color: Colors.white,
  //       borderRadius: BorderRadius.circular(16),
  //       boxShadow: [
  //         BoxShadow(
  //           color: Colors.black.withOpacity(0.08),
  //           blurRadius: 20,
  //           offset: const Offset(0, 4),
  //           spreadRadius: 0,
  //         ),
  //         BoxShadow(
  //           color: Colors.black.withOpacity(0.04),
  //           blurRadius: 4,
  //           offset: const Offset(0, 1),
  //           spreadRadius: 0,
  //         ),
  //       ],
  //     ),
  //     child: Column(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       children: [
  //         // Header Section
  //         Container(
  //           padding: const EdgeInsets.all(20),
  //           decoration: const BoxDecoration(
  //             color: Color(0xFFF8FAFC),
  //             borderRadius: BorderRadius.only(
  //               topLeft: Radius.circular(16),
  //               topRight: Radius.circular(16),
  //             ),
  //           ),
  //           child: Row(
  //             children: [
  //               const Expanded(
  //                 child: Text(
  //                   'Order Summary',
  //                   style: TextStyle(
  //                     fontSize: 18,
  //                     fontWeight: FontWeight.w700,
  //                     color: Color(0xFF1E293B),
  //                     letterSpacing: -0.5,
  //                   ),
  //                 ),
  //               ),
  //             ],
  //           ),
  //         ),

  //         // Product Section with GetX reactive state
  //         Padding(
  //           padding: const EdgeInsets.all(20),
  //           child: Obx(() {
  //             if (controller.isProductLoading.value) {
  //               return _buildLoadingState();
  //             }

  //             if (controller.productNotFound.value) {
  //               return _buildErrorState();
  //             }

  //             return _buildProductInfo(controller);
  //           }),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Widget _buildLoadingState() {
  //   return Container(
  //     padding: const EdgeInsets.all(32),
  //     child: const Center(
  //       child: Column(
  //         children: [
  //           SizedBox(
  //             height: 32,
  //             width: 32,
  //             child: CircularProgressIndicator(
  //               strokeWidth: 3,
  //               valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF3B82F6)),
  //             ),
  //           ),
  //           SizedBox(height: 12),
  //           Text(
  //             'Loading product details...',
  //             style: TextStyle(
  //               color: Color(0xFF64748B),
  //               fontSize: 14,
  //               fontWeight: FontWeight.w500,
  //             ),
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  // Widget _buildErrorState() {
  //   return Container(
  //     padding: const EdgeInsets.all(20),
  //     decoration: BoxDecoration(
  //       color: const Color(0xFFFEF2F2),
  //       borderRadius: BorderRadius.circular(12),
  //       border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.2)),
  //     ),
  //     child: Row(
  //       children: [
  //         Container(
  //           padding: const EdgeInsets.all(8),
  //           decoration: BoxDecoration(
  //             color: const Color(0xFFEF4444),
  //             borderRadius: BorderRadius.circular(8),
  //           ),
  //           child: const Icon(
  //             Icons.error_outline,
  //             color: Colors.white,
  //             size: 20,
  //           ),
  //         ),
  //         const SizedBox(width: 12),
  //         const Expanded(
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Text(
  //                 'Product Not Found',
  //                 style: TextStyle(
  //                   color: Color(0xFFDC2626),
  //                   fontSize: 14,
  //                   fontWeight: FontWeight.w600,
  //                 ),
  //               ),
  //               SizedBox(height: 2),
  //               Text(
  //                 'Unable to load product information',
  //                 style: TextStyle(color: Color(0xFF991B1B), fontSize: 12),
  //               ),
  //             ],
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Widget _buildProductInfo(OrderDetailController controller) {
  //   final product = controller.productData;
  //   final imageUrl = product['imageUrl'] ?? '';
  //   final productName = product['name'] ?? 'Unknown Product';
  //   final productId = controller.orderData['productID'];
  //   final quantity = controller.orderData['nos'];
  //   final name = controller.nameData['name'] ?? 'Unknown Salesman';

  //   return Column(
  //     children: [
  //       // Product Card
  //       Container(
  //         padding: const EdgeInsets.all(16),
  //         decoration: BoxDecoration(
  //           color: const Color(0xFFFAFAFA),
  //           borderRadius: BorderRadius.circular(12),
  //           border: Border.all(color: const Color(0xFFE2E8F0)),
  //         ),
  //         child: Row(
  //           children: [
  //             // Enhanced Product Image
  //             GestureDetector(
  //               onTap: () =>
  //                   _showFullScreenImage(Get.context!, imageUrl, productName),
  //               child: Hero(
  //                 tag: 'product_image_$productId',
  //                 child: Container(
  //                   height: 80,
  //                   width: 80,
  //                   decoration: BoxDecoration(
  //                     borderRadius: BorderRadius.circular(12),
  //                     boxShadow: [
  //                       BoxShadow(
  //                         color: Colors.black.withOpacity(0.1),
  //                         blurRadius: 8,
  //                         offset: const Offset(0, 2),
  //                       ),
  //                     ],
  //                   ),
  //                   child: ClipRRect(
  //                     borderRadius: BorderRadius.circular(12),
  //                     child: imageUrl.isNotEmpty
  //                         ? Image.network(
  //                             imageUrl,
  //                             fit: BoxFit.cover,
  //                             loadingBuilder:
  //                                 (context, child, loadingProgress) {
  //                                   if (loadingProgress == null) return child;
  //                                   return Container(
  //                                     color: const Color(0xFFF1F5F9),
  //                                     child: const Center(
  //                                       child: SizedBox(
  //                                         height: 24,
  //                                         width: 24,
  //                                         child: CircularProgressIndicator(
  //                                           strokeWidth: 2,
  //                                           valueColor:
  //                                               AlwaysStoppedAnimation<Color>(
  //                                                 Color(0xFF3B82F6),
  //                                               ),
  //                                         ),
  //                                       ),
  //                                     ),
  //                                   );
  //                                 },
  //                             errorBuilder: (context, error, stackTrace) =>
  //                                 Container(
  //                                   color: const Color(0xFFF1F5F9),
  //                                   child: const Icon(
  //                                     Icons.image_not_supported_outlined,
  //                                     color: Color(0xFF94A3B8),
  //                                     size: 32,
  //                                   ),
  //                                 ),
  //                           )
  //                         : Container(
  //                             color: const Color(0xFFF1F5F9),
  //                             child: const Icon(
  //                               Icons.inventory_2_outlined,
  //                               color: Color(0xFF94A3B8),
  //                               size: 32,
  //                             ),
  //                           ),
  //                   ),
  //                 ),
  //               ),
  //             ),
  //             const SizedBox(width: 16),

  //             // Product Details
  //             Expanded(
  //               child: Column(
  //                 crossAxisAlignment: CrossAxisAlignment.start,
  //                 children: [
  //                   Text(
  //                     productName,
  //                     style: const TextStyle(
  //                       fontWeight: FontWeight.w700,
  //                       fontSize: 16,
  //                       color: Color(0xFF1E293B),
  //                       height: 1.3,
  //                     ),
  //                     maxLines: 2,
  //                     overflow: TextOverflow.ellipsis,
  //                   ),
  //                   const SizedBox(height: 8),

  //                   // Product ID Row
  //                   Row(
  //                     children: [
  //                       Container(
  //                         padding: const EdgeInsets.symmetric(
  //                           horizontal: 6,
  //                           vertical: 2,
  //                         ),
  //                         decoration: BoxDecoration(
  //                           color: const Color(0xFFE2E8F0),
  //                           borderRadius: BorderRadius.circular(4),
  //                         ),
  //                         child: const Text(
  //                           'ID',
  //                           style: TextStyle(
  //                             fontSize: 10,
  //                             fontWeight: FontWeight.w600,
  //                             color: Color(0xFF475569),
  //                           ),
  //                         ),
  //                       ),
  //                       const SizedBox(width: 8),
  //                       Text(
  //                         productId.toString(),
  //                         style: const TextStyle(
  //                           fontSize: 13,
  //                           color: Color(0xFF64748B),
  //                           fontWeight: FontWeight.w500,
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                   const SizedBox(height: 8),

  //                   // Quantity Row
  //                   Row(
  //                     children: [
  //                       const Icon(
  //                         Icons.shopping_bag_outlined,
  //                         size: 16,
  //                         color: Color(0xFF64748B),
  //                       ),
  //                       const SizedBox(width: 6),
  //                       Text(
  //                         'Quantity: ',
  //                         style: const TextStyle(
  //                           fontSize: 13,
  //                           color: Color(0xFF64748B),
  //                           fontWeight: FontWeight.w500,
  //                         ),
  //                       ),
  //                       Container(
  //                         padding: const EdgeInsets.symmetric(
  //                           horizontal: 8,
  //                           vertical: 2,
  //                         ),
  //                         decoration: BoxDecoration(
  //                           color: const Color(0xFF3B82F6),
  //                           borderRadius: BorderRadius.circular(12),
  //                         ),
  //                         child: Text(
  //                           quantity.toString(),
  //                           style: const TextStyle(
  //                             fontSize: 12,
  //                             fontWeight: FontWeight.w700,
  //                             color: Colors.white,
  //                           ),
  //                         ),
  //                       ),
  //                     ],
  //                   ),

  //                   Row(
  //                     children: [
  //                       Container(
  //                         padding: const EdgeInsets.symmetric(
  //                           horizontal: 6,
  //                           vertical: 2,
  //                         ),
  //                         decoration: BoxDecoration(
  //                           color: const Color(0xFFE2E8F0),
  //                           borderRadius: BorderRadius.circular(4),
  //                         ),
  //                         child: const Text(
  //                           'salesmen name',
  //                           style: TextStyle(
  //                             fontSize: 10,
  //                             fontWeight: FontWeight.w600,
  //                             color: Color(0xFF475569),
  //                           ),
  //                         ),
  //                       ),
  //                       const SizedBox(width: 8),
  //                       Text(
  //                         name.toString(),
  //                         style: const TextStyle(
  //                           fontSize: 13,
  //                           color: Color(0xFF64748B),
  //                           fontWeight: FontWeight.w500,
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                 ],
  //               ),
  //             ),
  //           ],
  //         ),
  //       ),

  //       const SizedBox(height: 16),

  //       // Additional Info Section
  //       Container(
  //         padding: const EdgeInsets.all(12),
  //         decoration: BoxDecoration(
  //           color: const Color(0xFFF0F9FF),
  //           borderRadius: BorderRadius.circular(8),
  //           border: Border.all(color: const Color(0xFFBAE6FD)),
  //         ),
  //         child: Row(
  //           children: [
  //             const Icon(
  //               Icons.info_outline,
  //               size: 16,
  //               color: Color(0xFF0284C7),
  //             ),
  //             const SizedBox(width: 8),
  //             const Expanded(
  //               child: Text(
  //                 'Tap on the product image to view full screen',
  //                 style: TextStyle(
  //                   fontSize: 12,
  //                   color: Color(0xFF0369A1),
  //                   fontWeight: FontWeight.w500,
  //                 ),
  //               ),
  //             ),
  //           ],
  //         ),
  //       ),
  //     ],
  //   );
  // }

  // Full screen image viewer method
  void _showFullScreenImage(
    BuildContext context,
    String imageUrl,
    String productName,
  ) {
    if (imageUrl.isEmpty) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black87,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.zero,
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: double.infinity,
              height: double.infinity,
              color: Colors.transparent,
              child: Center(
                child: Hero(
                  tag: 'product_image_${orderData['productID']}',
                  child: Container(
                    margin: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      child: InteractiveViewer(
                        minScale: 0.5,
                        maxScale: 3.0,
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.contain,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Container(
                              width: 200,
                              height: 200,
                              color: Colors.white,
                              child: const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF9B0062),
                                ),
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 200,
                              height: 200,
                              color: Colors.white,
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.error_outline,
                                    color: Color(0xFF6B7280),
                                    size: 48,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Failed to load image',
                                    style: TextStyle(
                                      color: Color(0xFF6B7280),
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCustomerInfoSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Customer Information',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 16),
          _buildModernInfoRow(
            Icons.person_outline,
            'Customer Name',
            orderData['name']?.toString() ?? 'N/A',
            Color(0xFF3B82F6),
          ),
          const SizedBox(height: 16),
          _buildModernInfoRow(
            Icons.badge_outlined,
            'Customer ID',
            orderData['customerId']?.toString() ?? 'N/A',
            Color(0xFF3B82F6),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Delivery Address',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.location_on_outlined,
                        size: 20,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Delivery Address',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  orderData['address']?.toString() ?? 'No address provided',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1E293B),
                    height: 1.5,
                  ),
                ),
                if (orderData['place'] != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    orderData['place'].toString(),
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemarksSection() {
    final hasRemarks =
        orderData['remark'] != null &&
        orderData['remark'].toString().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Notes',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: hasRemarks
                  ? const Color(0xFFF0F9FF)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasRemarks
                    ? const Color(0xFFBAE6FD)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: hasRemarks
                        ? const Color(0xFF3B82F6).withOpacity(0.1)
                        : const Color(0xFF94A3B8).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    hasRemarks ? Icons.note_outlined : Icons.note_add_outlined,
                    size: 20,
                    color: hasRemarks
                        ? const Color(0xFF3B82F6)
                        : const Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    hasRemarks
                        ? orderData['remark'].toString()
                        : 'No additional notes for this order',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: hasRemarks
                          ? const Color(0xFF1E293B)
                          : const Color(0xFF94A3B8),
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernInfoRow(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
