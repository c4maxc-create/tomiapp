import 'package:flutter/material.dart';

import 'messaging/tomi_notifications_bot_page.dart';
import 'model.dart';
import 'wallet/wallet_page.dart';
import 'widgets.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key, required this.store});
  final TomiStore store;

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  final search = TextEditingController();
  String filter = 'all';

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    final q = search.text.trim().toLowerCase();
    final unreadTotal = widget.store.chats.fold<int>(
      0,
      (sum, c) => sum + c.unread,
    );
    final rows = widget.store.chats.where((c) {
      if (filter == 'unread' && c.unread <= 0) return false;
      if (filter == 'groups' && c.username != 'friends') return false;
      if (q.isNotEmpty &&
          !c.name.toLowerCase().contains(q) &&
          !c.messages.any((m) => m.text.toLowerCase().contains(q))) {
        return false;
      }
      return true;
    }).toList();
    return TomiAmbientBackdrop(
      child: Column(
        children: [
          TomiTopBar(
            coins: widget.store.coins,
            onWalletTap: () => WalletPage.open(context),
            actions: [
              IconButton(
                tooltip: 'محادثة جديدة',
                onPressed: () => showInfo(
                  context,
                  'محادثة جديدة',
                  'إنشاء المجموعات والبحث الحقيقي متاحان بالنسخة المتصلة.',
                ),
                icon: Icon(
                  Icons.edit_note_rounded,
                  color: p.text,
                  size: 26,
                ),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              key: const PageStorageKey('chats-scroll'),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
              children: [
                Text(
                  'المحادثات',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'بحث في المحادثات...',
                    prefixIcon: Icon(Icons.search_rounded, color: p.muted),
                    filled: true,
                    fillColor: p.raised,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: p.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: p.border),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      TomiFilterPill(
                        label: 'الكل',
                        selected: filter == 'all',
                        onTap: () => setState(() => filter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      TomiFilterPill(
                        label: 'غير مقروءة',
                        badgeCount: unreadTotal > 0 ? unreadTotal : null,
                        selected: filter == 'unread',
                        onTap: () => setState(() => filter = 'unread'),
                      ),
                      const SizedBox(width: 8),
                      TomiFilterPill(
                        label: 'المجموعات',
                        selected: filter == 'groups',
                        onTap: () => setState(() => filter = 'groups'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Online friends strip
                SizedBox(
                  height: 64 + MediaQuery.textScalerOf(context).scale(22),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final name in const [
                        'أحمد',
                        'نور',
                        'سيف',
                        'مريم',
                        'زينب',
                      ])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 14),
                          child: Column(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Avatar(name, size: 54),
                                  Positioned(
                                    left: 1,
                                    bottom: 1,
                                    child: Container(
                                      width: 13,
                                      height: 13,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF22C55E),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: p.background,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                name,
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                if (filter == 'all' && q.isEmpty)
                  TomiBotPinnedRow(
                    unreadCount: 3,
                    onTap: () => TomiNotificationsBotPage.open(context),
                  ),
                for (var i = 0; i < rows.length; i++) ...[
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        widget.store.markRead(rows[i]);
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ChatPage(store: widget.store, chat: rows[i]),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                rows[i].username == 'friends'
                                    ? Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: TomiGradients.goldBadge,
                                          border: Border.all(
                                            color: p.accent.withValues(
                                              alpha: .55,
                                            ),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.groups_rounded,
                                          color: TomiColors.accentSoft,
                                        ),
                                      )
                                    : Avatar(rows[i].name, size: 52),
                                if (rows[i].username != 'friends')
                                  Positioned(
                                    left: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF22C55E),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: p.background,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    rows[i].name,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: p.text,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    rows[i].messages.isEmpty
                                        ? 'ابدأ المحادثة'
                                        : rows[i].messages.last.text,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.muted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  rows[i].unread > 0 ? 'الآن' : 'أمس',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: rows[i].unread > 0
                                        ? p.accentSoft
                                        : p.muted,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                if (rows[i].unread > 0)
                                  Container(
                                    constraints: const BoxConstraints(
                                      minWidth: 22,
                                      minHeight: 22,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: TomiColors.accent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '${rows[i].unread}',
                                      style: const TextStyle(
                                        color: Color(0xFF0A0B0E),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  )
                                else
                                  Icon(
                                    Icons.done_all_rounded,
                                    size: 16,
                                    color: p.muted,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Divider(height: 1, color: p.divider),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.store, required this.chat});
  final TomiStore store;
  final DemoChat chat;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final input = TextEditingController();
  final scroll = ScrollController();

  @override
  void dispose() {
    input.dispose(); scroll.dispose(); super.dispose();
  }

  void send() {
    if (input.text.trim().isEmpty) return;
    widget.store.sendMessage(widget.chat, input.text);
    input.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) {
        scroll.animateTo(scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final p = TomiPalette.of(context);
      return Scaffold(
        backgroundColor: p.background,
        appBar: AppBar(
          backgroundColor: p.surface,
          titleSpacing: 0,
          title: Row(
            children: [
              Avatar(widget.chat.name, size: 32),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.chat.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: p.text,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'معاينة اتصال صوتي',
              icon: const Icon(Icons.call_outlined),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      CallPreviewPage(name: widget.chat.name, video: false),
                ),
              ),
            ),
            IconButton(
              tooltip: 'معاينة اتصال فيديو',
              icon: const Icon(Icons.videocam_outlined),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      CallPreviewPage(name: widget.chat.name, video: true),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: TinyLabel('معاينة محلية • الرسائل لا تُرسل إلى أشخاص'),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scroll,
                  padding: const EdgeInsets.all(16),
                  itemCount: widget.chat.messages.length,
                  itemBuilder: (context, index) {
                    final message = widget.chat.messages[index];
                    return Align(
                      alignment: message.mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .78,
                        ),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: message.mine
                              ? (p.isDark
                                    ? TomiColors.outgoing
                                    : const Color(0xFFF9EED4))
                              : p.surface,
                          border: Border.all(
                            color: message.mine
                                ? (p.isDark
                                      ? const Color(0xFF4B3D22)
                                      : const Color(0xFFDFC48B))
                                : p.border,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          message.text,
                          style: TextStyle(height: 1.6, color: p.text),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'الوسائط',
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      onPressed: () => showInfo(
                        context,
                        'وسائط المحادثة',
                        'الصور والفيديو والتسجيلات الصوتية تُضاف في مرحلة الوسائط.\nتقدر الآن تجرّب كتابة الرسائل ومظهر المحادثة.',
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        key: const Key('message-input'),
                        controller: input,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => send(),
                        decoration: const InputDecoration(
                          hintText: 'اكتب رسالتك...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      key: const Key('send-message'),
                      tooltip: 'إرسال',
                      onPressed: send,
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class CallPreviewPage extends StatefulWidget {
  const CallPreviewPage({super.key, required this.name, required this.video});
  final String name;
  final bool video;

  @override
  State<CallPreviewPage> createState() => _CallPreviewPageState();
}

class _CallPreviewPageState extends State<CallPreviewPage> {
  bool muted = false;
  bool camera = true;
  bool speaker = true;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          widget.video ? 'معاينة اتصال فيديو' : 'معاينة اتصال صوتي',
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 20),
            const Center(
              child: TinyLabel('واجهة تجريبية • لا توجد مكالمة نشطة'),
            ),
            const SizedBox(height: 34),
            Center(child: Avatar(widget.name, size: 116, highlight: true)),
            const SizedBox(height: 20),
            Text(
              widget.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.bold,
                color: p.text,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'جرّب ترتيب أزرار الاتصال',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.muted),
            ),
            if (widget.video) ...[
              const SizedBox(height: 26),
              TomiCard(
                child: Column(
                  children: [
                    Icon(
                      camera
                          ? Icons.videocam_outlined
                          : Icons.videocam_off_outlined,
                      size: 64,
                      color: p.accent,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      camera
                          ? 'مساحة الفيديو • بدون تشغيل الكاميرا'
                          : 'الكاميرا متوقفة في المعاينة',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.text),
                    ),
                  ],
                ),
              ),
            ],
      const SizedBox(height: 34),
      Wrap(alignment: WrapAlignment.center, spacing: 14, runSpacing: 14, children: [
        IconButton.filledTonal(tooltip: 'الميكروفون في المعاينة',
          onPressed: () => setState(() => muted = !muted),
          icon: Icon(muted ? Icons.mic_off_rounded : Icons.mic_rounded)),
        if (widget.video) IconButton.filledTonal(tooltip: 'الكاميرا في المعاينة',
          onPressed: () => setState(() => camera = !camera),
          icon: Icon(camera ? Icons.videocam_rounded : Icons.videocam_off_rounded)),
        IconButton.filledTonal(tooltip: 'السماعة في المعاينة',
          onPressed: () => setState(() => speaker = !speaker),
          icon: Icon(speaker ? Icons.volume_up_rounded : Icons.volume_off_rounded)),
        IconButton.filled(tooltip: 'إغلاق المعاينة', style: IconButton.styleFrom(
          backgroundColor: const Color(0xFFC9546B), foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(context), icon: const Icon(Icons.call_end_rounded)),
      ]),
    ])),
    );
  }
}
