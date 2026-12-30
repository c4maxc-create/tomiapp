import 'dart:async';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import '../accounts/account_controller.dart';
import '../design/tomi_tokens.dart';

class LiveSetup {
  const LiveSetup({required this.microphone, required this.front});
  final bool microphone, front;
}

class LiveSetupPage extends StatefulWidget {
  const LiveSetupPage({super.key, required this.accounts, required this.title});
  final AccountController accounts;
  final String title;
  @override
  State<LiveSetupPage> createState() => _LiveSetupPageState();
}

class _LiveSetupPageState extends State<LiveSetupPage>
    with WidgetsBindingObserver {
  lk.LocalVideoTrack? camera;
  lk.LocalAudioTrack? microphone;
  bool busy = false, front = true, mic = true, closed = false;
  String? error;
  final lease = Object();
  Future<void>? work, release;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.accounts.liveMediaLease = lease;
    work = prepare();
  }

  Future<void> prepare() async {
    busy = true;
    try {
      final video = await lk.LocalVideoTrack.createCameraTrack(
        const lk.CameraCaptureOptions(
          params: lk.VideoParameters(
            dimensions: lk.VideoDimensions(1280, 720),
            encoding: lk.VideoEncoding(maxBitrate: 2500000, maxFramerate: 30),
          ),
        ),
      );
      camera = video;
      if (closed) {
        await video.dispose();
        return;
      }
      microphone = await lk.LocalAudioTrack.create(
        const lk.AudioCaptureOptions(stopAudioCaptureOnMute: true),
      );
      if (closed) {
        await microphone?.dispose();
        return;
      }
    } catch (_) {
      error =
          'ما نكدر نجهّز الكاميرا أو المايك. اسمح لهم من إعدادات الهاتف ثم جرّب مرة ثانية.';
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> closeTracks() => release ??= () async {
    closed = true;
    try {
      await work;
    } catch (_) {}
    await camera?.dispose();
    await microphone?.dispose();
    if (identical(widget.accounts.liveMediaLease, lease))
      widget.accounts.liveMediaLease = null;
  }();
  Future<void> finish(bool start) async {
    final result = LiveSetup(microphone: mic, front: front);
    await closeTracks();
    if (mounted) Navigator.pop(context, start ? result : null);
  }

  Future<void> flip() async {
    if (camera == null || busy) return;
    try {
      front = !front;
      await camera!.setCameraPosition(
        front ? lk.CameraPosition.front : lk.CameraPosition.back,
      );
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => error = 'تعذّر تبديل الكاميرا.');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) unawaited(finish(false));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(closeTracks());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return PopScope(
      canPop: closed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(finish(false));
      },
      child: Scaffold(
        backgroundColor: p.isDark ? const Color(0xFF0B111E) : p.background,
        appBar: AppBar(
          backgroundColor: p.isDark ? const Color(0xFF0B111E) : p.background,
          title: const Text('تجهيز البث'),
          leading: IconButton(
            onPressed: () => finish(false),
            icon: const Icon(Icons.close_rounded),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.isDark ? const Color(0xFF131C2E) : p.raised,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: const Color(0xFFFB7185).withAlpha(110),
                        width: 1.5,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          camera != null
                              ? lk.VideoTrackRenderer(
                                  camera!,
                                  fit: lk.VideoViewFit.cover,
                                )
                              : Center(
                                  child: busy
                                      ? const CircularProgressIndicator()
                                      : Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 68,
                                              height: 68,
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFFFB7185,
                                                ).withAlpha(32),
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                Icons.videocam_off_rounded,
                                                size: 34,
                                                color: p.isDark
                                                    ? Colors.white70
                                                    : p.muted,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              'معاينة الكاميرا',
                                              style: TextStyle(
                                                color: p.isDark
                                                    ? Colors.white70
                                                    : p.muted,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withAlpha(155),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withAlpha(45),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.visibility_off_outlined,
                                    size: 14,
                                    color: Color(0xFF5EEAD4),
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'معاينة خاصة',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.isDark ? const Color(0xFF131C2E) : p.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: p.isDark ? const Color(0xFF283754) : p.border,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'هذه معاينة خاصة على جهازك. البث يبدأ فقط عند ضغط الزر.',
                      style: TextStyle(color: p.muted, fontSize: 12.5),
                      textAlign: TextAlign.center,
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFFB7185),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: busy ? null : flip,
                        icon: const Icon(Icons.cameraswitch_rounded, size: 18),
                        label: const Text('تبديل الكاميرا'),
                      ),
                      OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () async {
                                final next = !mic;
                                try {
                                  if (next) {
                                    await microphone?.unmute();
                                  } else {
                                    await microphone?.mute();
                                  }
                                  if (mounted) setState(() => mic = next);
                                } catch (_) {
                                  if (mounted)
                                    setState(
                                      () => error = 'تعذّر تغيير حالة المايك.',
                                    );
                                }
                              },
                        icon: Icon(
                          mic ? Icons.mic_rounded : Icons.mic_off_rounded,
                          size: 18,
                          color: mic
                              ? const Color(0xFF5EEAD4)
                              : const Color(0xFFFB7185),
                        ),
                        label: Text(mic ? 'المايك مفتوح' : 'المايك مغلق'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFB3C7C),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed:
                          busy || camera == null || (mic && microphone == null)
                          ? null
                          : () => finish(true),
                      icon: const Icon(Icons.sensors_rounded),
                      label: const Text(
                        'ابدأ البث الآن',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
