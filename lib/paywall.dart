import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'design.dart';
import 'purchases.dart';

Future<void> showPurchasePaywall(
  BuildContext context,
  PurchaseService purchases,
) => Navigator.of(context).push<void>(
  CupertinoPageRoute(
    builder: (context) => PurchasePaywall(
      purchases: purchases,
      onUnlocked: () async {
        if (ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop();
        }
      },
    ),
  ),
);

class PurchasePaywall extends StatefulWidget {
  const PurchasePaywall({
    required this.purchases,
    required this.onUnlocked,
    this.onFree,
    this.onBack,
    super.key,
  });

  final PurchaseService purchases;
  final Future<void> Function() onUnlocked;
  final Future<void> Function()? onFree;
  final VoidCallback? onBack;

  @override
  State<PurchasePaywall> createState() => _PurchasePaywallState();
}

class _PurchasePaywallState extends State<PurchasePaywall> {
  Map<SubscriptionPlan, SubscriptionOffer>? _offers;
  SubscriptionPlan _plan = SubscriptionPlan.yearly;
  bool? _proStatus;
  bool _loadingOffers = false;
  bool _busy = false;
  String? _loadError;
  String? _notice;

  PurchaseService get _purchases => widget.purchases;

  @override
  void initState() {
    super.initState();
    _purchases.addListener(_onEntitlementChange);
    _load();
  }

  @override
  void dispose() {
    _purchases.removeListener(_onEntitlementChange);
    super.dispose();
  }

  void _onEntitlementChange() {
    final status = _purchases.proStatus;
    if (status == null || status == _proStatus) return;
    setState(() {
      _proStatus = status;
      _loadError = null;
    });
    if (status) {
      if (!_busy) _perform(widget.onUnlocked);
    } else if (_offers == null) {
      _loadOffers();
    }
  }

  Future<void> _load() async {
    final retryOffers = _proStatus == false;
    setState(() => _loadError = null);
    try {
      await _purchases.refresh();
    } catch (_) {
      if (mounted && _purchases.proStatus == null) {
        setState(
          () => _loadError = 'Could not check your subscription status.',
        );
        return;
      }
    }
    if (!mounted) return;
    _onEntitlementChange();
    if (retryOffers && _proStatus == false) await _loadOffers();
  }

  Future<void> _loadOffers() async {
    if (_loadingOffers) return;
    _loadingOffers = true;
    setState(() => _loadError = null);
    try {
      final offers = await _purchases.loadOffers();
      if (!mounted) return;
      setState(() {
        _offers = offers;
        if (offers.isNotEmpty && !offers.containsKey(_plan)) {
          _plan = offers.keys.first;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _loadError = 'Could not load store offers.');
    } finally {
      _loadingOffers = false;
    }
  }

  Future<void> _perform(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) _notice = 'Could not finish. Please try again.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _purchase({bool restore = false}) => _perform(() async {
    if (!restore && _purchases.proStatus != false) return;
    if (_purchases.isPreview && !restore) {
      final messenger = ScaffoldMessenger.of(context);
      await widget.onUnlocked();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Preview only. No purchase or trial started.'),
        ),
      );
      return;
    }
    final result = restore
        ? await _purchases.restore()
        : await _purchases.subscribe(_plan);
    if (!mounted) return;
    if (result == PurchaseOutcome.active || _purchases.hasPro) {
      await widget.onUnlocked();
    } else {
      _notice = switch (result) {
        PurchaseOutcome.cancelled => null,
        PurchaseOutcome.pending => 'Payment pending. Pro opens after approval.',
        _ when _purchases.isPreview =>
          'Store billing is not connected in preview.',
        _ when restore => 'No active CaloSnap Plus subscription was found.',
        _ => 'The store did not return an active CaloSnap Plus subscription.',
      };
    }
  });

  @override
  Widget build(BuildContext context) {
    final preview = _purchases.isPreview;
    final hasPro = _proStatus == true;
    final selected = _offers?[_plan];
    final trial = selected?.trial;
    final c = context.apple;
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: AppleContentTransition(
              stage: 'paywall',
              direction: widget.onBack == null ? 0 : 1,
              child: ApplePage(
                title: 'CaloSnap Plus',
                showBack: widget.onBack == null,
                leading: widget.onBack == null
                    ? null
                    : IconButton(
                        onPressed: _busy ? null : widget.onBack,
                        tooltip: 'Back',
                        icon: const Icon(CupertinoIcons.chevron_left, size: 20),
                      ),
                children: [
                  Eyebrow(
                    preview ? 'CALOSNAP PLUS · PREVIEW' : 'CALOSNAP PLUS',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Small snaps.\nBig habits.',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Take a photo to estimate portions, calories, and macros. Manual logging is always free.',
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: c.secondary),
                  ),
                  const SizedBox(height: 16),
                  if (hasPro)
                    const Text('CaloSnap Plus is active.')
                  else if (_loadError case final message?) ...[
                    Text(message),
                    TextButton(
                      onPressed: _busy ? null : _load,
                      child: const Text('Retry'),
                    ),
                  ] else if (_offers == null)
                    const Center(child: CupertinoActivityIndicator())
                  else if (_offers!.isEmpty)
                    const Text('No subscription plans are available right now.')
                  else
                    for (final plan in SubscriptionPlan.values)
                      if (_offers![plan] case final offer?) ...[
                        ChoiceTile(
                          title:
                              '${plan.label} · ${offer.price} / ${plan.period}',
                          subtitle: [
                            if (offer.trial != null) '${offer.trial} free',
                            if (offer.intro != null) offer.intro!,
                            if (offer.trial != null || offer.intro != null)
                              'then ${offer.price} / ${plan.period}'
                            else
                              'Renews automatically',
                          ].join(' · '),
                          selected: _plan == plan,
                          onTap: () {
                            if (!_busy) setState(() => _plan = plan);
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                  if (preview)
                    Text(
                      'Preview pricing only. No purchase or trial starts.',
                      style: TextStyle(color: c.secondary),
                    ),
                  TextButton(
                    onPressed: _busy ? null : () => _purchase(restore: true),
                    child: const Text('Restore purchases'),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            minimum: AppleSpace.page,
            child: Column(
              children: [
                if (_notice case final notice?)
                  Semantics(liveRegion: true, child: Text(notice)),
                PrimaryButton(
                  hasPro
                      ? 'Continue'
                      : trial == null
                      ? 'Subscribe'
                      : 'Start ${trial.replaceFirst(' ', '-').replaceFirst(RegExp(r's$'), '')} free trial',
                  icon: CupertinoIcons.sparkles,
                  onPressed: _busy
                      ? null
                      : hasPro
                      ? () => _perform(widget.onUnlocked)
                      : selected == null
                      ? null
                      : _purchase,
                ),
                if (widget.onFree case final onFree?)
                  TextButton(
                    onPressed: _busy ? null : () => _perform(onFree),
                    child: Text(
                      preview ? 'Continue in preview' : 'Continue free',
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
