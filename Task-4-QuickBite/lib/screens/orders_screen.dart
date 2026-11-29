import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../models/food_models.dart';
import '../state/quickbite_scope.dart';
import 'camera_overlay_screen.dart';

/// Order tracking screen with status timeline and camera/gallery review attachment.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  Future<void> _openPhotoCapture(BuildContext context, FoodOrder order) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CameraOverlayScreen(orderId: order.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = QuickBiteScope.of(context).store;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final orders = store.orders;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Orders & Tracking',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: QuickBiteTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Track live kitchen status, GPS drop-off, and attach food photos.',
                style: TextStyle(
                  fontSize: 13,
                  color: QuickBiteTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              if (orders.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 38,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: QuickBiteTheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: QuickBiteTheme.border),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.delivery_dining_outlined,
                        size: 46,
                        color: QuickBiteTheme.primary,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No orders placed yet',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Place an order from your Cart to track live status and notifications.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: QuickBiteTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...orders.map((order) {
                  final stepIndex = order.status.index;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: QuickBiteTheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: QuickBiteTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${order.id} • ${order.totalItemCount} items',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              '₹${order.totalInr.round()}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: QuickBiteTheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${order.deliveryLocation.label} (${order.deliveryLocation.formattedCoords})',
                          style: const TextStyle(
                            fontSize: 12,
                            color: QuickBiteTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: OrderStatus.values.map((s) {
                            final active = s.index <= stepIndex;
                            return Expanded(
                              child: Column(
                                children: [
                                  Container(
                                    height: 6,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? QuickBiteTheme.primary
                                          : QuickBiteTheme.border,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    s.name == 'outForDelivery'
                                        ? 'On Way'
                                        : s.name[0].toUpperCase() +
                                            s.name.substring(1),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: active
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                      color: active
                                          ? QuickBiteTheme.primary
                                          : QuickBiteTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        if (order.reviewPhoto != null) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              order.reviewPhoto!.bytes,
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          if (order.reviewNote.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Review Note: ${order.reviewNote}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                        ],
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (order.status != OrderStatus.delivered)
                              FilledButton.tonalIcon(
                                onPressed: () =>
                                    store.advanceOrderStatus(order.id),
                                icon: const Icon(Icons.fast_forward, size: 17),
                                label: const Text('Advance Status'),
                              ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _openPhotoCapture(context, order),
                              icon: const Icon(
                                Icons.camera_alt_outlined,
                                size: 17,
                              ),
                              label: Text(
                                order.reviewPhoto != null
                                    ? 'Update Photo'
                                    : 'Camera / Gallery Photo',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}
