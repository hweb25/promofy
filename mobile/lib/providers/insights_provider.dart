import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/insights_service.dart';

final insightsServiceProvider = Provider<InsightsService>((ref) => InsightsService());

typedef EventsKey = ({String businessId, int days});

final businessEventsProvider =
    FutureProvider.autoDispose.family<List<AnalyticsEvent>, EventsKey>((ref, key) async {
  return ref.read(insightsServiceProvider).fetchEvents(key.businessId, key.days);
});

final businessRedemptionsProvider =
    FutureProvider.autoDispose.family<List<BusinessRedemption>, String>((ref, businessId) async {
  return ref.read(insightsServiceProvider).fetchRedemptions(businessId, limit: 30);
});
