import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationHelper {
  static final NotificationHelper _instance = NotificationHelper._internal();
  factory NotificationHelper() => _instance;
  NotificationHelper._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  // 💡 알림 초기화 및 권한 요청
  Future<void> initNotification() async {
    // 안드로이드 초기화 설정 (앱 아이콘이 mipmap/ic_launcher 인 경우)
    const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS 초기화 설정 (권한 요청 포함)
    const DarwinInitializationSettings initializationSettingsIOS =
    DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    // 🔥 [수정] 최신 버전 버전 문법: settings 패라미터 이름을 명시해줍니다.
    await flutterLocalNotificationsPlugin.initialize(settings: initializationSettings);

    // 안드로이드 13 이상을 위한 명시적 권한 요청
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // 💡 진짜 푸시 알림을 띄우는 함수
  Future<void> showNotification({required String title, required String body}) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
    AndroidNotificationDetails(
      'budget_warning_channel', // 채널 ID
      '예산 경고 알림', // 채널 이름
      channelDescription: '설정한 경고 금액 초과 시 발송되는 알림입니다.',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: DarwinNotificationDetails(),
    );

    // 🔥 [수정] 최신 버전 문법: 모든 인자값에 이름(id, title, body, notificationDetails)을 매핑합니다.
    await flutterLocalNotificationsPlugin.show(
      id: 0, // 알림 고유 ID
      title: title,
      body: body,
      notificationDetails: platformChannelSpecifics,
    );
  }
}