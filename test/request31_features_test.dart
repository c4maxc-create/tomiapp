import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomi_app/src/activities/activity_center_page.dart';
import 'package:tomi_app/src/app.dart';
import 'package:tomi_app/src/design/tomi_theme.dart';
import 'package:tomi_app/src/messaging/tomi_notifications_bot_page.dart';
import 'package:tomi_app/src/wallet/wallet_page.dart';

void main() {
  tearDown(() {
    TomiThemeController.instance.setDark(true);
  });

  testWidgets('TopBar opens ActivityCenterPage and filters work cleanly', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const TomiApp(previewMode: true));
    await tester.pumpAndSettle();

    final activityBtn = find.byKey(const Key('topbar-activity-center')).first;
    expect(activityBtn, findsOneWidget);
    await tester.tap(activityBtn);
    await tester.pumpAndSettle();

    expect(find.byType(ActivityCenterPage), findsOneWidget);
    expect(find.text('مركز الأنشطة'), findsOneWidget);
    expect(find.text('توصية'), findsOneWidget);
    expect(find.text('طريق الأساطير'), findsOneWidget);

    await tester.tap(find.text('عروض'));
    await tester.pumpAndSettle();
    expect(find.text('عروض الشحن'), findsOneWidget);

    await tester.tap(find.text('عروض الشحن'));
    await tester.pumpAndSettle();
    expect(find.byType(WalletPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Chats inbox pins official tomi bot and CTA navigates to Activity Center',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const TomiApp(previewMode: true));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('nav-chats')));
      await tester.pumpAndSettle();

      final botRow = find.byKey(const Key('tomi-notifications-bot-row'));
      expect(botRow, findsOneWidget);
      expect(find.text('إشعارات tomi'), findsOneWidget);

      await tester.tap(botRow);
      await tester.pumpAndSettle();

      expect(find.byType(TomiNotificationsBotPage), findsOneWidget);
      expect(
        find.text('هذا الحساب الرسمي مخصص لإشعارات المنصة فقط'),
        findsOneWidget,
      );
      expect(find.text('عرض النشاط'), findsOneWidget);

      await tester.tap(find.text('عرض النشاط'));
      await tester.pumpAndSettle();
      expect(find.byType(ActivityCenterPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Live Dark/Light mode switch updates entire app and fits compact viewport',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const TomiApp(previewMode: true));
      await tester.pumpAndSettle();

      // Default is dark mode.
      expect(TomiThemeController.instance.isDark, isTrue);

      // Switch to Light Mode dynamically.
      TomiThemeController.instance.setDark(false);
      await tester.pumpAndSettle();

      expect(TomiThemeController.instance.isDark, isFalse);
      final scaffoldCtx = tester.element(find.byType(Scaffold).first);
      expect(Theme.of(scaffoldCtx).brightness, Brightness.light);

      // Traverse all 5 tabs in Light Mode at compact 320x640 viewport.
      for (final key in [
        'nav-home',
        'nav-chats',
        'nav-rooms',
        'nav-games',
        'nav-profile',
      ]) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'light-$key');
      }

      // Open WalletPage inside Light Mode with 2.0x text scaling.
      await tester.pumpWidget(
        MaterialApp(
          theme: TomiTheme.light(),
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(
              c,
            ).copyWith(textScaler: const TextScaler.linear(2.0)),
            child: w!,
          ),
          home: const WalletPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('wallet-offer-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('wallet-offer-5')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
