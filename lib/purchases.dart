enum SubscriptionPlan { yearly, monthly }

abstract interface class PurchaseService {
  Future<bool> subscribe(SubscriptionPlan plan);
  Future<bool> restore();
}

class PreviewPurchaseService implements PurchaseService {
  @override
  Future<bool> subscribe(SubscriptionPlan plan) async => false;

  @override
  Future<bool> restore() async => false;
}
