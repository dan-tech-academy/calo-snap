import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart' as rc;
import 'package:url_launcher/url_launcher.dart';

enum SubscriptionPlan {
  yearly('Yearly', 'year'),
  monthly('Monthly', 'month');

  const SubscriptionPlan(this.label, this.period);

  final String label;
  final String period;
}

enum PurchaseOutcome { active, noEntitlement, cancelled, pending }

class SubscriptionOffer {
  const SubscriptionOffer(this.price, {this.trial, this.intro});

  final String price;
  final String? trial;
  final String? intro;
}

abstract class PurchaseService extends ChangeNotifier {
  bool get isPreview => false;
  bool? get proStatus => false;
  bool get hasPro => proStatus ?? false;
  Future<void> refresh() async {}
  Future<Map<SubscriptionPlan, SubscriptionOffer>> loadOffers();
  Future<PurchaseOutcome> subscribe(SubscriptionPlan plan);
  Future<PurchaseOutcome> restore();
  Future<void> manageSubscription();
}

class PreviewPurchaseService extends PurchaseService {
  @override
  bool get isPreview => true;

  @override
  Future<Map<SubscriptionPlan, SubscriptionOffer>> loadOffers() async => const {
    SubscriptionPlan.yearly: SubscriptionOffer(r'$39.99', trial: '3 days'),
    SubscriptionPlan.monthly: SubscriptionOffer(r'$7.99', trial: '3 days'),
  };

  @override
  Future<PurchaseOutcome> subscribe(SubscriptionPlan plan) async =>
      PurchaseOutcome.noEntitlement;

  @override
  Future<PurchaseOutcome> restore() async => PurchaseOutcome.noEntitlement;

  @override
  Future<void> manageSubscription() async {}
}

PurchaseService createPurchaseService() {
  final key = kIsWeb
      ? ''
      : switch (defaultTargetPlatform) {
          TargetPlatform.android => const String.fromEnvironment(
            'REVENUECAT_ANDROID_KEY',
          ),
          TargetPlatform.iOS => const String.fromEnvironment(
            'REVENUECAT_IOS_KEY',
          ),
          _ => '',
        };
  return key.trim().isEmpty
      ? PreviewPurchaseService()
      : RevenueCatPurchaseService(
          key,
          const String.fromEnvironment(
            'REVENUECAT_ENTITLEMENT_ID',
            defaultValue: 'pro',
          ),
        );
}

class RevenueCatPurchaseService extends PurchaseService {
  RevenueCatPurchaseService(this._key, this._entitlement);

  final String _key;
  final String _entitlement;
  Future<void>? _configuration;
  rc.CustomerInfo? _customer;
  Map<SubscriptionPlan, rc.Package> _packages = {};

  @override
  bool? get proStatus =>
      _customer?.entitlements.active.containsKey(_entitlement);

  Future<void> _configure() async {
    await rc.Purchases.configure(rc.PurchasesConfiguration(_key));
    rc.Purchases.addCustomerInfoUpdateListener(_updateCustomer);
  }

  Future<void> _ready() async {
    final configuration = _configuration ??= _configure();
    try {
      await configuration;
    } catch (_) {
      if (_configuration == configuration) _configuration = null;
      rethrow;
    }
  }

  void _updateCustomer(rc.CustomerInfo customer) {
    final previous = proStatus;
    _customer = customer;
    if (proStatus != previous) notifyListeners();
  }

  @override
  Future<void> refresh() async {
    await _ready();
    _updateCustomer(await rc.Purchases.getCustomerInfo());
  }

  @override
  Future<Map<SubscriptionPlan, SubscriptionOffer>> loadOffers() async {
    await _ready();
    final current = (await rc.Purchases.getOfferings()).current;
    final packages = {
      SubscriptionPlan.yearly: ?current?.annual,
      SubscriptionPlan.monthly: ?current?.monthly,
    };
    Map<String, rc.IntroEligibility> eligibility = {};
    if (defaultTargetPlatform == TargetPlatform.iOS && packages.isNotEmpty) {
      try {
        eligibility =
            await rc.Purchases.checkTrialOrIntroductoryPriceEligibility(
              packages.values
                  .map((package) => package.storeProduct.identifier)
                  .toList(),
            );
      } catch (_) {
        // Use regular pricing if the store cannot establish eligibility.
      }
    }
    _packages = packages;
    return {
      for (final entry in packages.entries)
        entry.key: _offer(entry.value.storeProduct, eligibility),
    };
  }

  SubscriptionOffer _offer(
    rc.StoreProduct product,
    Map<String, rc.IntroEligibility> eligibility,
  ) {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final option = product.defaultOption;
      final free = option?.freePhase?.billingPeriod;
      final intro = option?.introPhase;
      final period = intro?.billingPeriod;
      return SubscriptionOffer(
        option?.fullPricePhase?.price.formatted ?? product.priceString,
        trial: free == null ? null : _duration(free.value, free.unit),
        intro: intro == null || period == null
            ? null
            : _intro(
                intro.price.formatted,
                period.value,
                period.unit,
                intro.billingCycleCount ?? 1,
              ),
      );
    }
    final intro = product.introductoryPrice;
    if (intro == null ||
        eligibility[product.identifier]?.status !=
            rc.IntroEligibilityStatus.introEligibilityStatusEligible) {
      return SubscriptionOffer(product.priceString);
    }
    return SubscriptionOffer(
      product.priceString,
      trial: intro.price == 0
          ? _duration(
              intro.periodNumberOfUnits * intro.cycles,
              intro.periodUnit,
            )
          : null,
      intro: intro.price == 0
          ? null
          : _intro(
              intro.priceString,
              intro.periodNumberOfUnits,
              intro.periodUnit,
              intro.cycles,
            ),
    );
  }

  String? _duration(int value, rc.PeriodUnit unit) =>
      value <= 0 || unit == rc.PeriodUnit.unknown
      ? null
      : '$value ${unit.name}${value == 1 ? '' : 's'}';

  String? _intro(String price, int value, rc.PeriodUnit unit, int cycles) {
    final duration = _duration(value, unit);
    if (duration == null) return null;
    return cycles > 1
        ? '$price every $duration for $cycles payments'
        : '$price for $duration';
  }

  PurchaseOutcome _accept(rc.CustomerInfo customer) {
    _updateCustomer(customer);
    return hasPro ? PurchaseOutcome.active : PurchaseOutcome.noEntitlement;
  }

  @override
  Future<PurchaseOutcome> subscribe(SubscriptionPlan plan) async {
    await _ready();
    final package = _packages[plan];
    if (package == null) return PurchaseOutcome.noEntitlement;
    try {
      final result = await rc.Purchases.purchase(
        rc.PurchaseParams.package(package),
      );
      return _accept(result.customerInfo);
    } on PlatformException catch (error) {
      switch (rc.PurchasesErrorHelper.getErrorCode(error)) {
        case rc.PurchasesErrorCode.purchaseCancelledError:
          return PurchaseOutcome.cancelled;
        case rc.PurchasesErrorCode.paymentPendingError:
          return PurchaseOutcome.pending;
        default:
          rethrow;
      }
    }
  }

  @override
  Future<PurchaseOutcome> restore() async {
    await _ready();
    return _accept(await rc.Purchases.restorePurchases());
  }

  @override
  Future<void> manageSubscription() async {
    try {
      await refresh();
    } catch (_) {
      // The store can still show its subscription settings offline.
    }
    final url = Uri.tryParse(_customer?.managementURL ?? '');
    final fallback = defaultTargetPlatform == TargetPlatform.iOS
        ? 'https://apps.apple.com/account/subscriptions'
        : 'https://play.google.com/store/account/subscriptions';
    final opened = await launchUrl(
      url?.scheme == 'https' ? url! : Uri.parse(fallback),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) throw StateError('Could not open subscription settings');
  }

  @override
  void dispose() {
    rc.Purchases.removeCustomerInfoUpdateListener(_updateCustomer);
    super.dispose();
  }
}
