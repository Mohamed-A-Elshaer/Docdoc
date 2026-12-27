import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class PayPalApprovalDialog extends StatefulWidget {
  const PayPalApprovalDialog({
    super.key,
    required this.url,
    required this.orderId,
  });

  final Uri url;
  final String orderId;

  static Future<bool> open(
      BuildContext context, Uri url, String orderId) async {
    if (!context.mounted) return false;
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => PayPalApprovalDialog(url: url, orderId: orderId),
        ) ??
        false;
  }

  @override
  State<PayPalApprovalDialog> createState() => _PayPalApprovalDialogState();
}

class _PayPalApprovalDialogState extends State<PayPalApprovalDialog> {
  late final StreamSubscription<Uri> _links;
  bool _launchFailed = false;

  @override
  void initState() {
    super.initState();
    _links = AppLinks().uriLinkStream.listen((link) {
      if (link.scheme != 'com.example.docdoc' ||
          link.host != 'paypal-callback' ||
          link.queryParameters['token'] != widget.orderId ||
          !const ['/approved', '/cancelled'].contains(link.path)) {
        return;
      }
      // The callback only requests verification. The server checks the capture.
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, link.path == '/approved');
      }
    });
    _launch();
  }

  Future<void> _launch() async {
    try {
      if (await launchUrl(widget.url, mode: LaunchMode.externalApplication)) {
        if (mounted) setState(() => _launchFailed = false);
        return;
      }
    } catch (_) {
      // The device may have no browser available.
    }
    if (mounted) setState(() => _launchFailed = true);
  }

  @override
  void dispose() {
    _links.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('PayPal'),
      content: Text(_launchFailed
          ? 'Could not open PayPal. Please try again.'
          : 'Approve your payment in PayPal. If you returned manually, tap Verify payment.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel')),
        TextButton(onPressed: _launch, child: const Text('Open PayPal')),
        if (!_launchFailed)
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Verify payment')),
      ],
    );
  }
}
