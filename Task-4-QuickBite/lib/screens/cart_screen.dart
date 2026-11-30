import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../models/food_models.dart';
import '../state/quickbite_scope.dart';
import '../widgets/veg_badge.dart';

/// Cart, coupon validation, GPS delivery confirmation, dynamic payments, and INR checkout.
class CartScreen extends StatefulWidget {
  const CartScreen({
    super.key,
    required this.onOrderPlaced,
  });

  final VoidCallback onOrderPlaced;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController _couponController = TextEditingController();

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _showAddPaymentDialog() async {
    final result = await showDialog<
        ({PaymentChannel channel, String label, String detail})>(
      context: context,
      builder: (_) => const _AddPaymentDialog(),
    );

    if (result != null && mounted) {
      await QuickBiteScope.of(context).store.addPaymentMethod(
            channel: result.channel,
            label: result.label,
            detail: result.detail,
          );
      if (mounted) {
        showQuickBiteSnackBar(
          context,
          message: 'Added payment method "${result.label}".',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = QuickBiteScope.of(context).store;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = store.cart;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Your Cart',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: QuickBiteTheme.textPrimary,
                      ),
                    ),
                  ),
                  if (items.isNotEmpty)
                    TextButton(
                      onPressed: store.clearCart,
                      child: const Text('Clear'),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (items.isEmpty)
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
                        Icons.shopping_bag_outlined,
                        size: 46,
                        color: QuickBiteTheme.primary,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Your cart is empty',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Add dishes from the Menu tab to start an order.',
                        style: TextStyle(
                          fontSize: 13,
                          color: QuickBiteTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                ...items.map((item) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: QuickBiteTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: QuickBiteTheme.border),
                    ),
                    child: Row(
                      children: [
                        VegIndicator(isVeg: item.dish.isVeg),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.dish.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              if (item.extraTopping)
                                const Text(
                                  'Extra Cheese / Ghee Dip (+₹40)',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: QuickBiteTheme.primary,
                                  ),
                                ),
                              Text(
                                '₹${item.lineTotalInr.round()}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: QuickBiteTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () =>
                                  store.decrementCartItem(item.lineKey),
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text(
                              '${item.quantity}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            IconButton(
                              onPressed: () => store.addToCart(
                                item.dish,
                                extraTopping: item.extraTopping,
                              ),
                              icon: const Icon(
                                Icons.add_circle_outline,
                                color: QuickBiteTheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: QuickBiteTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: QuickBiteTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Promo Code (Try WELCOME50 or QUICK20)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _couponController,
                              textCapitalization: TextCapitalization.characters,
                              decoration: const InputDecoration(
                                hintText: 'Enter coupon code',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.tonal(
                            onPressed: () {
                              final msg =
                                  store.applyCoupon(_couponController.text);
                              showQuickBiteSnackBar(context, message: msg);
                            },
                            child: const Text('Apply'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: QuickBiteTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: QuickBiteTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: QuickBiteTheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Deliver to: ${store.selectedLocation.label}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: store.isDetectingLocation
                                ? null
                                : () async {
                                    final err =
                                        await store.detectLiveGpsLocation();
                                    if (!context.mounted) return;
                                    showQuickBiteSnackBar(
                                      context,
                                      message: err ??
                                          'Live GPS: ${store.selectedLocation.formattedCoords}',
                                      isError: err != null,
                                    );
                                  },
                            child: const Text('Use GPS'),
                          ),
                        ],
                      ),
                      Text(
                        '${store.selectedLocation.formattedCoords} • ±${store.selectedLocation.accuracyMeters.round()}m',
                        style: const TextStyle(
                          fontSize: 12,
                          color: QuickBiteTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Payment Method',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _showAddPaymentDialog,
                            icon: const Icon(Icons.add, size: 17),
                            label: const Text('Add Payment'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ...store.paymentMethods.map((method) {
                        final selected = store.selectedPaymentId == method.id;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: selected
                                ? QuickBiteTheme.primary.withValues(alpha: 0.06)
                                : QuickBiteTheme.background,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: selected
                                    ? QuickBiteTheme.primary
                                    : QuickBiteTheme.border,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              dense: true,
                              leading: Icon(
                                method.channel.icon,
                                color: selected
                                    ? QuickBiteTheme.primary
                                    : QuickBiteTheme.textSecondary,
                              ),
                              title: Text(
                                method.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                              ),
                              subtitle: method.detail.isNotEmpty
                                  ? Text(
                                      method.detail,
                                      style: const TextStyle(fontSize: 12),
                                    )
                                  : null,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (method.isCustom &&
                                      store.paymentMethods.length > 1)
                                    IconButton(
                                      tooltip: 'Remove payment method',
                                      onPressed: () =>
                                          store.deletePaymentMethod(method.id),
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: QuickBiteTheme.danger,
                                      ),
                                    ),
                                  Icon(
                                    selected
                                        ? Icons.check_circle
                                        : Icons.circle_outlined,
                                    color: selected
                                        ? QuickBiteTheme.primary
                                        : QuickBiteTheme.textSecondary,
                                    size: 20,
                                  ),
                                ],
                              ),
                              onTap: () => store.selectPaymentMethod(method.id),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: QuickBiteTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: QuickBiteTheme.border),
                  ),
                  child: Column(
                    children: [
                      _BillRow('Item Subtotal', store.cartSubtotalInr),
                      if (store.cartDiscountInr > 0)
                        _BillRow(
                          'Promo Discount (${store.couponCode})',
                          -store.cartDiscountInr,
                          highlightColor: QuickBiteTheme.vegGreen,
                        ),
                      _BillRow('GST (5%)', store.cartGstInr),
                      _BillRow(
                        'Delivery Fee',
                        store.cartDeliveryFeeInr,
                        freeLabel:
                            store.cartDeliveryFeeInr == 0 ? 'FREE' : null,
                      ),
                      const Divider(height: 20, color: QuickBiteTheme.border),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Grand Total',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '₹${store.cartGrandTotalInr.round()}',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: QuickBiteTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final order = await store.placeOrder();
                      if (!context.mounted || order == null) return;
                      showQuickBiteSnackBar(
                        context,
                        message: 'Order ${order.id} placed!',
                      );
                      widget.onOrderPlaced();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: QuickBiteTheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(
                      'Place Order • ₹${store.cartGrandTotalInr.round()}',
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow(
    this.label,
    this.amount, {
    this.highlightColor,
    this.freeLabel,
  });

  final String label;
  final double amount;
  final Color? highlightColor;
  final String? freeLabel;

  @override
  Widget build(BuildContext context) {
    final text = freeLabel ??
        (amount < 0
            ? '-₹${amount.abs().toStringAsFixed(0)}'
            : '₹${amount.toStringAsFixed(0)}');
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              color: QuickBiteTheme.textSecondary,
            ),
          ),
          Text(
            text,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: highlightColor ?? QuickBiteTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddPaymentDialog extends StatefulWidget {
  const _AddPaymentDialog();

  @override
  State<_AddPaymentDialog> createState() => _AddPaymentDialogState();
}

class _AddPaymentDialogState extends State<_AddPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _labelCtrl = TextEditingController();
  final _detailCtrl = TextEditingController();
  var _selectedChannel = PaymentChannel.upi;

  @override
  void dispose() {
    _labelCtrl.dispose();
    _detailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Add Payment Method'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<PaymentChannel>(
                initialValue: _selectedChannel,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Payment Type'),
                items: PaymentChannel.values
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Row(
                          children: [
                            Icon(c.icon, size: 18),
                            const SizedBox(width: 8),
                            Text(c.label),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedChannel = val);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _labelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Method Name *',
                  hintText: 'e.g., Google Pay, HDFC Visa, Paytm',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter payment method name.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _detailCtrl,
                decoration: InputDecoration(
                  labelText: _selectedChannel == PaymentChannel.upi
                      ? 'UPI ID *'
                      : _selectedChannel == PaymentChannel.card
                          ? 'Last 4 Digits / Network *'
                          : 'Account / Note',
                  hintText: _selectedChannel == PaymentChannel.upi
                      ? 'e.g., name@okaxis'
                      : _selectedChannel == PaymentChannel.card
                          ? 'e.g., •••• 8821'
                          : 'e.g., Instant checkout',
                ),
                validator: (v) {
                  if (_selectedChannel == PaymentChannel.cod) {
                    return null;
                  }
                  if (v == null || v.trim().isEmpty) {
                    return 'Enter payment identifier or detail.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop((
                channel: _selectedChannel,
                label: _labelCtrl.text.trim(),
                detail: _detailCtrl.text.trim(),
              ));
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: QuickBiteTheme.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Save Method'),
        ),
      ],
    );
  }
}
