import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'design.dart';
import 'paywall.dart';
import 'purchases.dart';

class SubscriptionSettings extends StatefulWidget {
  const SubscriptionSettings({required this.purchases, super.key});

  final PurchaseService purchases;

  @override
  State<SubscriptionSettings> createState() => _SubscriptionSettingsState();
}

class _SubscriptionSettingsState extends State<SubscriptionSettings> {
  bool _busy = false;
  String? _notice;

  Future<void> _perform(Future<String?> Function() action) async {
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final notice = await action();
      if (mounted) _notice = notice;
    } catch (_) {
      if (mounted) _notice = 'Could not finish. Please try again.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.purchases,
    builder: (context, child) {
      final purchases = widget.purchases;
      return Scaffold(
        body: ApplePage(
          title: 'Settings',
          showBack: true,
          children: [
            const Eyebrow('SUBSCRIPTION'),
            const SizedBox(height: AppleSpace.m),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    purchases.isPreview
                        ? 'Store billing is not connected in preview.'
                        : purchases.hasPro
                        ? 'CaloSnap Plus is active.'
                        : 'Free plan',
                  ),
                  if (!purchases.isPreview && !purchases.hasPro)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => showPurchasePaywall(context, purchases),
                      child: const Text('View CaloSnap Plus'),
                    ),
                  TextButton(
                    onPressed: _busy || purchases.isPreview
                        ? null
                        : () => _perform(() async {
                            await purchases.manageSubscription();
                            return null;
                          }),
                    child: const Text('Manage subscription'),
                  ),
                  TextButton(
                    onPressed: _busy || purchases.isPreview
                        ? null
                        : () => _perform(() async {
                            final result = await purchases.restore();
                            return result == PurchaseOutcome.active
                                ? 'CaloSnap Plus is restored.'
                                : 'No active CaloSnap Plus subscription was found.';
                          }),
                    child: const Text('Restore purchases'),
                  ),
                ],
              ),
            ),
            if (_busy) const Center(child: CupertinoActivityIndicator()),
            if (_notice case final notice?)
              Semantics(liveRegion: true, child: Text(notice)),
          ],
        ),
      );
    },
  );
}
