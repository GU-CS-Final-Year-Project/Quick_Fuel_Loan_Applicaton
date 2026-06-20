import 'package:shared_preferences/shared_preferences.dart';

class BadgeStateService {
  static String _historySeenKey(int userId) => 'history_last_seen_$userId';
  static String _notificationsSeenKey(int userId) =>
      'notifications_last_seen_$userId';

  static Future<void> markHistorySeen(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historySeenKey(userId),
      DateTime.now().toIso8601String(),
    );
  }

  static Future<void> markNotificationsSeen(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _notificationsSeenKey(userId),
      DateTime.now().toIso8601String(),
    );
  }

  static Future<DateTime?> getHistoryLastSeen(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historySeenKey(userId));
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  static Future<DateTime?> getNotificationsLastSeen(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_notificationsSeenKey(userId));
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  static int countUnseenHistory({
    required List<dynamic> loans,
    required List<dynamic> payments,
    required DateTime? lastSeen,
  }) {
    if (lastSeen == null) {
      return loans.length + payments.length;
    }

    final unseenLoans = loans.where((loan) {
      final createdAt = DateTime.tryParse(loan['created_at']?.toString() ?? '');
      return createdAt != null && createdAt.isAfter(lastSeen);
    }).length;

    final unseenPayments = payments.where((payment) {
      final paidAt = DateTime.tryParse(
        payment['payment_date']?.toString() ??
            payment['created_at']?.toString() ??
            '',
      );
      return paidAt != null && paidAt.isAfter(lastSeen);
    }).length;

    return unseenLoans + unseenPayments;
  }

  static int countUnseenNotifications({
    required DateTime? lastSeen,
    required DateTime? currentLoanDate,
    required int unreadMessages,
    List<dynamic> payments = const [],
  }) {
    var count = unreadMessages;

    if (currentLoanDate != null &&
        (lastSeen == null || currentLoanDate.isAfter(lastSeen))) {
      count += 1;
    }

    count += payments.where((payment) {
      final paidAt = DateTime.tryParse(
        payment['payment_date']?.toString() ??
            payment['created_at']?.toString() ??
            '',
      );
      if (paidAt == null) return false;
      return lastSeen == null || paidAt.isAfter(lastSeen);
    }).length;

    return count;
  }
}
