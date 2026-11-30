/// Contract for local and push notifications.
abstract interface class NotificationService {
  Future<void> init();
  Future<bool> requestPermission();

  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  });

  Future<void> cancelNotification(int id);
  Future<void> cancelAll();

  /// Stream of notification payloads received when a tap opens the app.
  Stream<String?> get onNotificationTap;
}
