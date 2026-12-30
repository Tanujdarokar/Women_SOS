import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SubscriptionTier {
  free('Free', 'Essential Safety', 0),
  monthlyPro('Care+ Monthly', '₹99 / month', 99),
  annualPro('Care+ Family Annual', '₹799 / year', 799);

  final String title;
  final String priceLabel;
  final int priceAmount;
  const SubscriptionTier(this.title, this.priceLabel, this.priceAmount);
}

class SubscriptionState {
  final SubscriptionTier tier;
  final bool isPro;
  final DateTime? expiryDate;

  SubscriptionState({
    required this.tier,
    required this.isPro,
    this.expiryDate,
  });

  SubscriptionState copyWith({
    SubscriptionTier? tier,
    bool? isPro,
    DateTime? expiryDate,
  }) {
    return SubscriptionState(
      tier: tier ?? this.tier,
      isPro: isPro ?? this.isPro,
      expiryDate: expiryDate ?? this.expiryDate,
    );
  }
}

class SubscriptionNotifier extends Notifier<SubscriptionState> {
  static const String _keyTier = "sub_tier";
  static const String _keyExpiry = "sub_expiry";

  @override
  SubscriptionState build() {
    _loadSubscription();
    return SubscriptionState(
      tier: SubscriptionTier.free,
      isPro: false,
    );
  }

  Future<void> _loadSubscription() async {
    final prefs = await SharedPreferences.getInstance();
    final tierIndex = prefs.getInt(_keyTier) ?? 0;
    final expiryStr = prefs.getString(_keyExpiry);

    final safeIndex = (tierIndex >= 0 && tierIndex < SubscriptionTier.values.length)
        ? tierIndex
        : 0;
    var tier = SubscriptionTier.values[safeIndex];
    DateTime? expiry;
    if (expiryStr != null) {
      expiry = DateTime.tryParse(expiryStr);
    }

    if (expiry != null && expiry.isBefore(DateTime.now())) {
      tier = SubscriptionTier.free;
      expiry = null;
      await prefs.setInt(_keyTier, tier.index);
      await prefs.remove(_keyExpiry);
    }

    final isPro = tier != SubscriptionTier.free;
    state = SubscriptionState(
      tier: tier,
      isPro: isPro,
      expiryDate: expiry,
    );
  }

  Future<bool> subscribe(SubscriptionTier tier) async {
    final prefs = await SharedPreferences.getInstance();
    final isPro = tier != SubscriptionTier.free;
    final expiry = isPro
        ? (tier == SubscriptionTier.annualPro
            ? DateTime.now().add(const Duration(days: 365))
            : DateTime.now().add(const Duration(days: 30)))
        : null;

    await prefs.setInt(_keyTier, tier.index);
    if (expiry != null) {
      await prefs.setString(_keyExpiry, expiry.toIso8601String());
    } else {
      await prefs.remove(_keyExpiry);
    }

    state = SubscriptionState(
      tier: tier,
      isPro: isPro,
      expiryDate: expiry,
    );
    return true;
  }

  Future<void> cancelSubscription() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyTier, SubscriptionTier.free.index);
    await prefs.remove(_keyExpiry);

    state = SubscriptionState(
      tier: SubscriptionTier.free,
      isPro: false,
    );
  }
}

final subscriptionProvider =
    NotifierProvider<SubscriptionNotifier, SubscriptionState>(SubscriptionNotifier.new);
