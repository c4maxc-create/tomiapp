import 'package:flutter/material.dart';

import 'activities/activity_center_page.dart';
import 'model.dart';
import 'wallet/wallet_page.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.store});
  final TomiStore store;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return TomiAmbientBackdrop(
      child: Column(
        children: [
          TomiTopBar(
            coins: store.coins,
            onWalletTap: () => WalletPage.open(context),
            onSearchTap: () => showInfo(
              context,
              'البحث',
              'البحث عن الأشخاص متاح بالنسخة المتصلة.',
            ),
            onNotificationsTap: () => ActivityCenterPage.open(context),
            actions: [
              IconButton(
                key: const Key('compose-post'),
                tooltip: 'نشر نص',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                onPressed: () => composeText(context, store),
                icon: Icon(
                  Icons.add_box_outlined,
                  color: p.text,
                  size: 23,
                ),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              key: const PageStorageKey('home-scroll'),
              padding: const EdgeInsets.fromLTRB(0, 6, 0, 110),
              children: [
                SizedBox(
                  height: 108,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    children: [
                      StoryCircle(
                        name: 'قصتك',
                        add: true,
                        onTap: () => store.myStories.isEmpty
                            ? composeText(context, store, story: true)
                            : Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => StoryPage(
                                    name: store.displayName,
                                    text: store.myStories.first,
                                    onAdd: () => composeText(
                                      context,
                                      store,
                                      story: true,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                      for (final (name, isLive) in const [
                        ('أحمد', true),
                        ('نور', false),
                        ('مريم', false),
                        ('ياسر', false),
                      ])
                        StoryCircle(
                          name: name,
                          live: isLive,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => StoryPage(
                                name: name,
                                text:
                                    'لحظة حلوة، وأصدقاء أجمل ✨\nمعاينة ستوري tomi',
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Divider(height: 1, color: p.divider),
                for (final post in store.posts) ...[
                  PostCard(store: store, post: post),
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

class StoryCircle extends StatelessWidget {
  const StoryCircle({
    super.key,
    required this.name,
    required this.onTap,
    this.add = false,
    this.live = false,
  });
  final String name;
  final VoidCallback onTap;
  final bool add;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 12),
      child: SizedBox(
        width: 70,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 66,
                height: 66,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: add ? null : TomiGradients.storyRing,
                        border: add
                            ? Border.all(color: p.border, width: 1.5)
                            : null,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: p.background,
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(2),
                        child: Avatar(name, size: 52),
                      ),
                    ),
                    if (add)
                      Positioned(
                        bottom: 0,
                        left: 0,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: p.isDark ? Colors.white : p.text,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: p.background,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            Icons.add_rounded,
                            color: p.isDark
                                ? const Color(0xFF0A0B0E)
                                : Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    if (live)
                      Positioned(
                        bottom: -4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: TomiColors.pink,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: p.background,
                              width: 1.4,
                            ),
                          ),
                          child: const Text(
                            'مباشر',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: p.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.store, required this.post});
  final TomiStore store;
  final DemoPost post;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    final secondaryIcon = p.isDark ? const Color(0xFFD5DAE5) : p.text;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(post.isMine ? store.displayName : post.name, size: 42),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            post.isMine ? store.displayName : post.name,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: p.text,
                            ),
                          ),
                        ),
                        if (post.verified) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.verified_rounded,
                            size: 15,
                            color: p.accent,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      'منذ ساعتين',
                      style: TextStyle(color: p.muted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              Icon(Icons.more_horiz_rounded, color: p.muted),
            ],
          ),
          if (post.kind != 'text') ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: () => showInfo(
                  context,
                  'معاينة الوسائط',
                  'هذا تصميم بطاقة ${post.kind == 'video' ? 'فيديو' : 'صورة'}.\nنشر وتشغيل ملفات الصور والفيديو متاحان بالنسخة المتصلة.',
                ),
                child: LandscapeArt(video: post.kind == 'video'),
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Text(
              post.text,
              style: TextStyle(height: 1.65, fontSize: 15.5, color: p.text),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              InkWell(
                key: Key('like-${post.id}'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => store.toggleLike(post),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        post.liked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: TomiColors.pink,
                        size: 22,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        formatTomiCompact(post.likes),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => showComments(context, store, post),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 20,
                        color: secondaryIcon,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${post.comments.length}',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Icon(Icons.send_rounded, size: 20, color: secondaryIcon),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'حفظ المنشور',
                onPressed: () => store.toggleSave(post),
                icon: Icon(
                  post.saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: post.saved ? p.accent : secondaryIcon,
                  size: 22,
                ),
              ),
            ],
          ),
          if (post.kind != 'text') ...[
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${post.isMine ? store.displayName : post.name}  ',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: p.text,
                    ),
                  ),
                  TextSpan(text: post.text),
                ],
              ),
              style: TextStyle(
                height: 1.5,
                color: p.isDark ? const Color(0xFFD5DAE5) : p.text,
                fontSize: 13.5,
              ),
            ),
          ],
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () => showComments(context, store, post),
            child: Text(
              'عرض جميع التعليقات (${post.comments.length})',
              style: TextStyle(color: p.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> composeText(BuildContext context, TomiStore store, {bool story = false}) {
  return showModalBottomSheet<void>(context: context, isScrollControlled: true,
    showDragHandle: true, builder: (_) => ComposeSheet(store: store, story: story));
}

class ComposeSheet extends StatefulWidget {
  const ComposeSheet({super.key, required this.store, required this.story});
  final TomiStore store;
  final bool story;

  @override
  State<ComposeSheet> createState() => _ComposeSheetState();
}

class _ComposeSheetState extends State<ComposeSheet> {
  final controller = TextEditingController();

  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.story ? 'ستوري نصية' : 'نشر نص',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: TomiPalette.of(context).text)),
          const SizedBox(height: 6),
          Text('نشر تجريبي داخل جلسة التطبيق.', style: TextStyle(color: TomiPalette.of(context).muted)),
          const SizedBox(height: 18),
          TextField(key: const Key('post-input'), controller: controller,
            style: TextStyle(color: TomiPalette.of(context).text),
            minLines: 3, maxLines: 6, maxLength: 500,
            decoration: const InputDecoration(hintText: 'شنو تحب تشارك اليوم؟')),
          const SizedBox(height: 12),
          FilledButton.icon(key: const Key('publish-post'),
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              if (widget.story) { widget.store.addStory(controller.text); }
              else { widget.store.addPost(controller.text); }
              showNote(context, widget.story ? 'تمت إضافة الستوري التجريبية' : 'تم نشر النص التجريبي');
              Navigator.pop(context);
            }, icon: const Icon(Icons.send_rounded), label: const Text('نشر')),
        ],
      )),
    );
}

Future<void> showComments(BuildContext context, TomiStore store, DemoPost post) {
  return showModalBottomSheet<void>(context: context, isScrollControlled: true,
    showDragHandle: true, builder: (_) => CommentsSheet(store: store, post: post));
}

class CommentsSheet extends StatefulWidget {
  const CommentsSheet({super.key, required this.store, required this.post});
  final TomiStore store;
  final DemoPost post;

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final controller = TextEditingController();

  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: widget.store,
      builder: (context, _) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('التعليقات', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .35),
            child: SingleChildScrollView(child: Column(children: [
              if (widget.post.comments.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('كن أول من يعلّق 💜')),
              for (final comment in widget.post.comments) ListTile(
                leading: Avatar(widget.store.displayName, size: 36),
                title: Text(comment), subtitle: Text(widget.store.displayName)),
            ]))),
          Row(children: [
            Expanded(child: TextField(controller: controller,
              decoration: const InputDecoration(hintText: 'اكتب تعليقك'))),
            IconButton.filled(onPressed: () {
              widget.store.addComment(widget.post, controller.text); controller.clear();
            }, icon: const Icon(Icons.send_rounded)),
          ]),
        ]),
      ));
}

class StoryPage extends StatelessWidget {
  const StoryPage({super.key, required this.name, required this.text, this.onAdd});
  final String name;
  final String text;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        title: Text(name, style: TextStyle(color: p.text, fontWeight: FontWeight.w800)),
        actions: [
          if (onAdd != null)
            IconButton(
              tooltip: 'ستوري جديدة',
              onPressed: onAdd,
              icon: Icon(Icons.add, color: p.text),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: p.accent.withValues(alpha: p.isDark ? .35 : .48),
              width: 1.2,
            ),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: p.isDark
                  ? const [Color(0xFF3E2D5C), Color(0xFF1F1C36), Color(0xFF121626)]
                  : const [Color(0xFFFFFBF2), Color(0xFFF6E7C8), Color(0xFFECD7B0)],
            ),
          ),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                decoration: BoxDecoration(
                  color: p.isDark
                      ? Colors.black.withValues(alpha: .36)
                      : Colors.white.withValues(alpha: .82),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: p.accent.withValues(alpha: p.isDark ? .42 : .5),
                  ),
                ),
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    height: 1.65,
                    fontWeight: FontWeight.w800,
                    color: p.isDark ? Colors.white : p.text,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
