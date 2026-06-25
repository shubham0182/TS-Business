import 'dart:html' as html;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shop/domain/entities/shop.dart';
import '../../domain/entities/cart_item.dart';

class BillPreviewSheet extends StatefulWidget {
  final String shopName;
  final Shop shop;
  final List<CartItem> cartItems;
  final double totalAmount;

  const BillPreviewSheet({
    super.key,
    required this.shopName,
    required this.shop,
    required this.cartItems,
    required this.totalAmount,
  });

  @override
  State<BillPreviewSheet> createState() => _BillPreviewSheetState();
}

class _BillPreviewSheetState extends State<BillPreviewSheet> {
  final GlobalKey _billKey = GlobalKey();
  bool _isDownloading = false;

  String get _formattedDate =>
      DateFormat('dd-MM-yyyy hh:mm a').format(DateTime.now());

  Future<void> _downloadBill() async {
    setState(() => _isDownloading = true);
    try {
      final boundary = _billKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final data = byteData.buffer.asUint8List();
      final blob = html.Blob([data], 'image/png');
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute('download', 'bill_${DateTime.now().millisecondsSinceEpoch}.png')
        ..click();
      html.Url.revokeObjectUrl(url);
    } catch (_) {}
    setState(() => _isDownloading = false);
  }

  Future<void> _shareWhatsApp() async {
    final numberController = TextEditingController();

    final number = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Customer WhatsApp Number'),
        content: TextField(
          controller: numberController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            hintText: 'e.g. 919876543210',
            helperText: 'Include country code without +',
            helperMaxLines: 2,
            prefixText: 'wa.me/',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, numberController.text.trim()),
            child: const Text('Share'),
          ),
        ],
      ),
    );

    if (number == null || number.isEmpty) return;

    final ownerPhone = widget.shop.phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final itemsText = widget.cartItems.map((item) {
      return '${item.quantity}x ${item.product.name} - ₹${item.total.toStringAsFixed(2)}';
    }).join('\n');

    final message = Uri.encodeComponent(
      '📄 *${widget.shopName}*\n'
      '${widget.shop.addressLine1}\n'
      '${widget.shop.addressLine2.isNotEmpty ? '${widget.shop.addressLine2}\n' : ''}'
      '${_formattedDate}\n'
      '━━━━━━━━━━━━━━━━\n'
      '$itemsText\n'
      '━━━━━━━━━━━━━━━━\n'
      '*Total: ₹${widget.totalAmount.toStringAsFixed(2)}*\n\n'
      '📞 Owner: wa.me/$ownerPhone',
    );

    final url = 'https://wa.me/$number?text=$message';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }

  void _printReceipt() {
    Navigator.pop(context, 'print');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 8),
          Text('Bill Preview', style: TextStyle(
            fontSize: 18, fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          )),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: RepaintBoundary(
                key: _billKey,
                child: _buildBillPreview(theme),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: theme.colorScheme.outlineVariant),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: _buildShareButton(
                    icon: Icons.download_rounded,
                    label: 'Download',
                    color: theme.colorScheme.primary,
                    isLoading: _isDownloading,
                    onTap: _downloadBill,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildShareButton(
                    icon: Icons.chat_rounded,
                    label: 'WhatsApp',
                    color: theme.colorScheme.tertiary,
                    onTap: _shareWhatsApp,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildShareButton(
                    icon: Icons.print_rounded,
                    label: 'Print',
                    color: theme.colorScheme.secondary,
                    onTap: _printReceipt,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildShareButton({
    required IconData icon,
    required String label,
    required Color color,
    bool isLoading = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            if (isLoading)
              SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: color))
            else
              Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildBillPreview(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Text(widget.shopName.toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
          ),
          const SizedBox(height: 4),
          if (widget.shop.addressLine1.isNotEmpty)
            Text(widget.shop.addressLine1,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
            ),
          if (widget.shop.addressLine2.isNotEmpty)
            Text(widget.shop.addressLine2,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
            ),
          if (widget.shop.phoneNumber.isNotEmpty)
            Text(widget.shop.phoneNumber,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
            ),
          const SizedBox(height: 4),
          Text(_formattedDate,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Divider(thickness: 1, color: theme.colorScheme.outlineVariant),
          // Header row
          Row(
            children: [
              Expanded(flex: 3, child: Text('Item', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurfaceVariant))),
              Expanded(flex: 1, child: Text('Price', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurfaceVariant))),
              Expanded(flex: 1, child: Text('Total', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurfaceVariant))),
            ],
          ),
          Divider(thickness: 1, color: theme.colorScheme.outlineVariant),
          // Items
          ...widget.cartItems.map((item) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(flex: 3,
                  child: Text('${item.quantity}x ${item.product.name}',
                    style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(flex: 1,
                  child: Text('₹${item.product.price.toStringAsFixed(2)}',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
                Expanded(flex: 1,
                  child: Text('₹${item.total.toStringAsFixed(2)}',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface),
                  ),
                ),
              ],
            ),
          )),
          Divider(thickness: 1, color: theme.colorScheme.outlineVariant),
          // Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('TOTAL', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
              Text('₹${widget.totalAmount.toStringAsFixed(2)}',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Footer
          if (widget.shop.footerText.isNotEmpty)
            Text(widget.shop.footerText,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: theme.colorScheme.onSurfaceVariant),
            ),
          if (widget.shop.upiId.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('UPI: ${widget.shop.upiId}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}
