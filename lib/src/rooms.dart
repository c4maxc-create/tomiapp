import 'package:flutter/material.dart';

import 'activities/activity_center_page.dart';
import 'design/tomi_scene_art.dart';
import 'model.dart';
import 'profile.dart';
import 'wallet/wallet_page.dart' as wallet;
import 'widgets.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key, required this.store});
  final TomiStore store;

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  String subTab = 'rooms';
  String filter = 'الكل';

  @override
  Widget build(BuildContext context) {
    final baseRooms = const [
      (
        title: 'سهرة بغداد',
        topic: 'العراق • سوالف',
        level: 10,
        count: '1.4K',
        scene: TomiRoomScene.baghdad,
        cat: 'سوالف',
      ),
      (
        title: 'ديوان الشعر',
        topic: 'العراق • شعر',
        level: 7,
        count: '420',
        scene: TomiRoomScene.poetry,
        cat: 'شعر',
      ),
      (
        title: 'تحدي جاكارو',
        topic: 'العراق • ألعاب',
        level: 5,
        count: '285',
        scene: TomiRoomScene.jackaroo,
        cat: 'ألعاب',
      ),
      (
        title: 'قهوة وموسيقى',
        topic: 'العراق • موسيقى',
        level: 8,
        count: '190',
        scene: TomiRoomScene.coffee,
        cat: 'موسيقى',
      ),
    ];
    final filtered = baseRooms
        .where((r) => filter == 'الكل' || r.cat == filter)
        .toList();
    return TomiAmbientBackdrop(
      child: Column(
        children: [
          TomiTopBar(
            coins: widget.store.coins,
            onWalletTap: () => wallet.WalletPage.open(context),
            onSearchTap: () => showInfo(
              context,
              'البحث',
              'البحث عن الغرف متاح بالنسخة المتصلة.',
            ),
            onNotificationsTap: () => ActivityCenterPage.open(context),
          ),
          TomiSubTabBar(
            activeId: subTab,
            onSelected: (id) => setState(() => subTab = id),
            items: const [
              TomiSubTabItem(id: 'following', label: 'المتابعة'),
              TomiSubTabItem(id: 'rooms', label: 'رومات صوتية'),
              TomiSubTabItem(id: 'live', label: 'بث مباشر'),
            ],
          ),
          Expanded(
            child: ListView(
              key: const PageStorageKey('rooms-scroll'),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
              children: [
                if (subTab == 'live')
                  _previewLiveContent(context)
                else ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 15,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          TomiPalette.of(context).heroStart,
                          TomiPalette.of(context).heroEnd,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: TomiPalette.of(
                          context,
                        ).accent.withValues(alpha: .52),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: TomiPalette.of(
                              context,
                            ).accent.withValues(alpha: .16),
                            border: Border.all(
                              color: TomiPalette.of(
                                context,
                              ).accent.withValues(alpha: .7),
                            ),
                          ),
                          child: Icon(
                            Icons.mic_external_on_rounded,
                            color: TomiPalette.of(context).accentSoft,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'إنشاء روم جديد',
                                style: TextStyle(
                                  color: TomiPalette.of(context).text,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                'افتح غرفتك الصوتية وادعُ أصدقائك',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: TomiPalette.of(context).muted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: InkWell(
                              onTap: () => showInfo(
                                context,
                                'إنشاء روم',
                                'هذه معاينة التصميم. الإنشاء الحقيقي يعمل عند الاتصال بالخدمة.',
                              ),
                              borderRadius: BorderRadius.circular(
                                TomiRadius.pill,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  gradient: TomiGradients.brand,
                                  borderRadius: BorderRadius.circular(
                                    TomiRadius.pill,
                                  ),
                                  boxShadow: TomiShadows.accentGlow,
                                ),
                                child: const Text(
                                  '+ إنشاء',
                                  style: TextStyle(
                                    color: Color(0xFF13100A),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final value in const [
                          'الكل',
                          'سوالف',
                          'موسيقى',
                          'ألعاب',
                          'شعر',
                        ]) ...[
                          TomiFilterPill(
                            label: value,
                            selected: filter == value,
                            onTap: () => setState(() => filter = value),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.90,
                        ),
                    itemBuilder: (context, i) {
                      final r = filtered[i];
                      final demoRoom =
                          TomiStore.rooms[i % TomiStore.rooms.length];
                      return InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                RoomPage(store: widget.store, room: demoRoom),
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: TomiColors.accent.withValues(alpha: .28),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              TomiRoomSceneArt(scene: r.scene),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withValues(alpha: .32),
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: .86),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 9,
                                right: 9,
                                left: 9,
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xCC3B2E16),
                                            borderRadius: BorderRadius.circular(
                                              TomiRadius.pill,
                                            ),
                                            border: Border.all(
                                              color: TomiColors.accent
                                                  .withValues(alpha: .55),
                                            ),
                                          ),
                                          child: Text(
                                            '◆ Lv ${r.level}',
                                            textDirection: TextDirection.ltr,
                                            style: const TextStyle(
                                              color: TomiColors.accentSoft,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(
                                              alpha: .58,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              TomiRadius.pill,
                                            ),
                                          ),
                                          child: Text(
                                            'ılı ${r.count}',
                                            textDirection: TextDirection.ltr,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Positioned(
                                right: 10,
                                left: 10,
                                bottom: 10,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      r.topic,
                                      style: const TextStyle(
                                        color: Color(0xFFD0D5E0),
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewLiveContent(BuildContext context) {
    final p = TomiPalette.of(context);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [p.heroStart, p.heroEnd],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: p.accent.withValues(alpha: .48)),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: TomiColors.pink.withValues(alpha: .16),
                  border: Border.all(
                    color: TomiColors.pink.withValues(alpha: .65),
                  ),
                ),
                child: const Icon(
                  Icons.videocam_rounded,
                  color: TomiColors.pink,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ابدأ بث مباشر',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'شارك لحظتك بالفيديو مباشرة مع متابعيك',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.muted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: TomiColors.pink,
                  borderRadius: BorderRadius.circular(TomiRadius.pill),
                ),
                child: const Text(
                  'بدء البث',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.86,
          ),
          itemBuilder: (context, i) {
            const items = [
              ('سيف — سوالف ليلية', '2.1K', false),
              ('نور × أحمد • تحدي', '1.3K', true),
              ('علي — عزف مباشر', '890', false),
              ('مريم — جلسة قهوة', '540', false),
            ];
            final (title, viewers, pk) = items[i];
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: pk
                      ? p.accent.withValues(alpha: .52)
                      : p.border.withValues(alpha: .55),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  TomiLiveCardArt(seed: i, inPk: pk),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: .28),
                          Colors.transparent,
                          Colors.black.withValues(alpha: .85),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 9,
                    right: 9,
                    left: 9,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: TomiColors.pink,
                            borderRadius: BorderRadius.circular(
                              TomiRadius.pill,
                            ),
                          ),
                          child: const Text(
                            '• مباشر',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (pk) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              gradient: TomiGradients.brand,
                              borderRadius: BorderRadius.circular(
                                TomiRadius.pill,
                              ),
                            ),
                            child: const Text(
                              'PK',
                              style: TextStyle(
                                color: Color(0xFF13100A),
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: .55),
                            borderRadius: BorderRadius.circular(
                              TomiRadius.pill,
                            ),
                          ),
                          child: Text(
                            '👁 $viewers',
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    right: 10,
                    left: 10,
                    bottom: 10,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class RoomPage extends StatefulWidget {
  const RoomPage({super.key, required this.store, required this.room});
  final TomiStore store;
  final DemoRoom room;

  @override
  State<RoomPage> createState() => _RoomPageState();
}

class _RoomPageState extends State<RoomPage> {
  bool muted = true;
  final input = TextEditingController();
  final messages = <String>['علي: أهلًا بيكم 💜', 'فاطمة: منو جاهز للأسئلة؟'];

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void send() {
    if (input.text.trim().isEmpty) return;
    setState(
      () => messages.add('${widget.store.displayName}: ${input.text.trim()}'),
    );
    input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        title: Text(widget.room.title),
        actions: [
          IconButton(
            tooltip: 'معلومات الغرفة',
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () => showInfo(
              context,
              'الغرفة التجريبية',
              'هذه معاينة المقاعد والدردشة والهدايا.\nالميكروفون لا يسجّل صوتًا، ولا يوجد أشخاص متصلون فعليًا.',
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Align(
              alignment: Alignment.centerRight,
              child: TinyLabel('معاينة • بدون بث صوتي'),
            ),
            const SizedBox(height: 16),
            TomiCard(
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 8,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisExtent: 112,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 8,
                ),
                itemBuilder: (context, index) {
                  final names = [
                    widget.store.displayName,
                    'علي',
                    'فاطمة',
                    'محمد',
                  ];
                  return Column(
                    children: [
                      if (index < 4)
                        Avatar(names[index], size: 48, highlight: index == 0)
                      else
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: p.raised,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: p.accent.withValues(alpha: .42),
                            ),
                          ),
                          child: Icon(
                            Icons.mic_rounded,
                            color: p.accent,
                          ),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        index < 4 ? names[index] : 'مقعد فارغ',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: p.muted),
                      ),
                      const SizedBox(height: 3),
                      Icon(
                        index == 0 && !muted
                            ? Icons.mic_rounded
                            : Icons.mic_off_rounded,
                        size: 13,
                        color: p.muted,
                      ),
                    ],
                  );
                },
              ),
            ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => setState(() => muted = !muted),
                icon: Icon(muted ? Icons.mic_off_rounded : Icons.mic_rounded),
                label: Text(
                  muted ? 'فتح المايك • معاينة' : 'كتم المايك • معاينة',
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () => showGifts(context, widget.store),
                icon: const Icon(Icons.card_giftcard_rounded),
                label: const Text('هدايا'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const SectionHeading('دردشة الغرفة'),
          for (final message in messages)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TomiCard(
                padding: const EdgeInsets.all(13),
                child: Text(message),
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: input,
                  onSubmitted: (_) => send(),
                  decoration: const InputDecoration(
                    hintText: 'شاركنا سوالفك...',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'إرسال',
                onPressed: send,
                icon: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}
