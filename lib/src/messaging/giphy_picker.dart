import 'dart:async';

import 'package:flutter/material.dart';

import '../accounts/account_controller.dart';
import '../preferences/network_media_image.dart';
import 'chat_widgets.dart';

class GiphyGifItem {
  const GiphyGifItem({
    required this.id,
    required this.title,
    required this.previewUrl,
    required this.url,
  });
  final String id, title, previewUrl, url;
  factory GiphyGifItem.fromJson(Map<String, dynamic> d) => GiphyGifItem(
    id: d['id'] as String,
    title: d['title'] as String? ?? '',
    previewUrl: d['previewUrl'] as String? ?? '',
    url: d['url'] as String? ?? '',
  );
}

/// Unified GIF panel combining live GIPHY search/trending with instant
/// built-in animated TOMI GIFs and device GIF picker.
class ChatGiphyPicker extends StatefulWidget {
  const ChatGiphyPicker({
    super.key,
    required this.accounts,
    required this.onSelectSticker,
    required this.onPickDeviceGif,
    this.picking = false,
  });

  final AccountController accounts;
  final void Function(String stickerId) onSelectSticker;
  final VoidCallback onPickDeviceGif;
  final bool picking;

  @override
  State<ChatGiphyPicker> createState() => _ChatGiphyPickerState();
}

class _ChatGiphyPickerState extends State<ChatGiphyPicker> {
  final search = TextEditingController();
  Timer? debounce;
  bool loading = false;
  bool configured = false;
  bool loadedOnce = false;
  String? error;
  int epoch = 0;
  List<GiphyGifItem> items = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(load(''));
    });
  }

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  void onQueryChanged(String value) {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) unawaited(load(value.trim()));
    });
    setState(() {});
  }

  Future<void> load(String query) async {
    final run = ++epoch;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await widget.accounts.chatRequest(
        'GET',
        '/v1/chat/gifs',
        query: {
          if (query.isNotEmpty) 'q': query,
          'limit': '24',
        },
      );
      if (!mounted || run != epoch) return;
      final raw = (data['items'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(GiphyGifItem.fromJson)
          .where((g) => isGiphyStickerId(g.id))
          .toList();
      setState(() {
        configured = data['configured'] == true;
        items = raw;
        loadedOnce = true;
        loading = false;
      });
    } catch (_) {
      if (!mounted || run != epoch) return;
      setState(() {
        configured = false;
        items = const [];
        loadedOnce = true;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ChatPalette.of(context);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 2, 10, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                        ),
                        onPressed: widget.picking
                            ? null
                            : widget.onPickDeviceGif,
                        icon: const Icon(Icons.gif_box_outlined, size: 17),
                        label: const Text(
                          'GIF من جهازك',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    MediaQuery.withNoTextScaling(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: p.raised,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: p.line.withValues(alpha: .65),
                          ),
                        ),
                        child: Text(
                          configured ? 'GIPHY • متصل' : 'GIPHY',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: configured ? p.accent : p.muted,
                            letterSpacing: .5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 56,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: animatedStickerIds.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final id = animatedStickerIds[i];
                      return InkWell(
                        key: ValueKey('chat-sticker-$id'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => widget.onSelectSticker(id),
                        child: Container(
                          width: 60,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: p.raised.withValues(alpha: .72),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: p.line.withValues(alpha: .5),
                            ),
                          ),
                          child: Center(child: TomiSticker(id: id, size: 46)),
                        ),
                      );
                    },
                  ),
                ),
                if (configured || items.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  TextField(
                    key: const Key('chat-giphy-search'),
                    controller: search,
                    onChanged: onQueryChanged,
                    style: TextStyle(fontSize: 13.5, color: p.text),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'ابحث في GIPHY…',
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
                      suffixIcon: search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'مسح البحث',
                              onPressed: () {
                                search.clear();
                                unawaited(load(''));
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                  ),
                ],
                if (loading)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
              ],
            ),
          ),
        ),
        if (items.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(10, 2, 10, 12),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 118,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1.15,
              ),
              delegate: SliverChildBuilderDelegate((context, i) {
                final g = items[i];
                return InkWell(
                  key: ValueKey('chat-giphy-${g.id}'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => widget.onSelectSticker(g.id),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.raised,
                        border: Border.all(
                          color: p.line.withValues(alpha: .45),
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: NetworkMediaImage(
                        g.previewUrl.isNotEmpty ? g.previewUrl : g.url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Center(
                          child: Icon(
                            Icons.gif_box_rounded,
                            color: p.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }, childCount: items.length),
            ),
          )
        else if (loadedOnce && configured && !loading)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              child: Text(
                'ماكو نتائج GIF مطابقة للبحث.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.muted, fontSize: 12),
              ),
            ),
          )
        else if (loadedOnce && !configured && !loading)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
              child: Text(
                'مكتبة GIPHY المباشرة تتفعّل تلقائيًا عند إضافة مفتاح GIPHY على الخادم.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.muted, fontSize: 11),
              ),
            ),
          ),
      ],
    );
  }
}
