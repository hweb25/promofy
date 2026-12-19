import 'package:flutter_test/flutter_test.dart';
import 'package:promofy/models/redemption.dart';
import 'package:promofy/services/gamification.dart';

Redemption r(String biz, int daysAgo, bool used) {
  final d = DateTime.now().subtract(Duration(days: daysAgo));
  return Redemption(
      id: '$biz$daysAgo', promotionId: 'p', consumerId: 'c', businessId: biz, redemptionCode: 'X', qrData: 'X',
      status: used ? 'redeemed' : 'claimed', claimedAt: d, redeemedAt: used ? d : null, expiresAt: d.add(const Duration(hours: 1)));
}

void main() {
  test('points, levels and streak', () {
    final g = Gamification.compute(redemptions: [r('a', 0, true), r('b', 7, true), r('c', 14, true), r('a', 15, false)], stamps: 2, favorites: 3);
    // 4 claims*10 + 3 used*40 + 3 places*25 + 2 stamps*15 + 3 fav*5 + 3 weeks*20
    expect(g.points, 40 + 120 + 75 + 30 + 60); // favorites give no points
    expect(g.streakWeeks, greaterThanOrEqualTo(3));
    expect(g.level.index, 2);
    expect(Gamification.compute(redemptions: const []).points, 0);
  });

}
