import 'package:eduma_app/Screen/CourseVideoPlayer.dart';
import 'package:eduma_app/Screen/newVideoPage.dart';
import 'package:eduma_app/config/utils/YoutubeHelper.dart';
import 'package:eduma_app/config/utils/navigatorKey.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

/// Ek chalti hui video. Badi screen aur mini player dono isi ko use karte
/// hain, isliye chhota/bada karne par video dobara load nahi hoti.
class VideoSession {
  VideoSession._(this.videoId, this.controller)
    : helper = YoutubeHelper(controller),
      _loggedIn = Hive.box('userBox').get('token') != null {
    controller.addListener(_onPlayerChange);
  }

  static Future<VideoSession> create(String videoId) async {
    final box = await Hive.openBox('userBox');
    final int savedPosition = box.get('pos_$videoId', defaultValue: 0);
    return VideoSession._(
      videoId,
      YoutubePlayerController(
        initialVideoId: YoutubePlayer.convertUrlToId(videoId) ?? videoId,
        flags: YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          startAt: savedPosition,
          disableDragSeek: false,
          loop: false,
          isLive: false,
          forceHD: false,
          enableCaption: YoutubeHelper.captionsOnAtStart,
          hideControls: false,
          controlsVisibleAtStart: true,
        ),
      ),
    );
  }

  final String videoId;
  final YoutubePlayerController controller;
  final YoutubeHelper helper;

  /// Isi key se player ek jagah se doosri jagah bina reload shift hota hai.
  final GlobalKey playerKey = GlobalKey();

  final bool _loggedIn;
  DateTime _lastProgressSave = DateTime.fromMillisecondsSinceEpoch(0);

  CourseVideoPlayer buildPlayer({bool mini = false, VoidCallback? onReady}) {
    return CourseVideoPlayer(
      key: playerKey,
      controller: controller,
      helper: helper,
      mini: mini,
      showVideoProgressIndicator: false,
      progressColors: const ProgressBarColors(
        playedColor: Colors.red,
        handleColor: Colors.redAccent,
      ),
      onReady: onReady,
    );
  }

  void _onPlayerChange() {
    // Har 100ms par save karne se video atakta tha, isliye 5 second me ek baar.
    if (!controller.value.isPlaying ||
        DateTime.now().difference(_lastProgressSave).inSeconds < 5) {
      return;
    }
    _lastProgressSave = DateTime.now();
    if (_loggedIn && Hive.box('userBox').get('token') == null) {
      MiniPlayer.close(); // Logout ho gaya
      return;
    }
    _saveProgress();
  }

  void _saveProgress() {
    if (!controller.value.isReady) return;
    Hive.box(
      'userBox',
    ).put('pos_$videoId', controller.value.position.inSeconds);
  }

  void dispose() {
    controller.removeListener(_onPlayerChange);
    if (!_loggedIn || Hive.box('userBox').get('token') != null) {
      _saveProgress();
    }
    helper.dispose();
    controller.dispose();
  }
}

/// YouTube jaisa chhota player jo video page se back aane par baaki screens
/// ke upar chalta rehta hai.
class MiniPlayer {
  MiniPlayer._();

  static VideoSession? _session;
  static OverlayEntry? _entry;
  static bool _opening = false;

  /// Video page se back aane par.
  static void show(VideoSession session) {
    final overlay = navigatorKey.currentState?.overlay;
    if (overlay == null) {
      _disposeWhenUnmounted(session);
      return;
    }
    close();
    session.helper.setZoom(1, Offset.zero);
    session.controller.updateValue(
      session.controller.value.copyWith(isControlsVisible: false),
    );
    _session = session;
    _entry = OverlayEntry(builder: (_) => _MiniPlayerView(session: session));
    overlay.insert(_entry!);
  }

  /// Kya ye video abhi mini player me chal rahi hai?
  static bool isPlaying(String videoId) => _session?.videoId == videoId;

  /// Mini player hata kar wahi chalti video badi screen ko de deta hai.
  static VideoSession? take() {
    final session = _session;
    _removeEntry();
    return session;
  }

  /// Mini player par tap: wapas badi screen.
  static void open() {
    final session = _session;
    if (session == null || _opening) return;
    _opening = true;
    navigatorKey.currentState
        ?.push(
          MaterialPageRoute(
            builder: (_) => NewVideoPage(videoId: session.videoId),
          ),
        )
        .whenComplete(() => _opening = false);
  }

  /// Close (X) button.
  static void close() {
    final session = _session;
    _removeEntry();
    if (session == null) return;
    session.controller.pause();
    _disposeWhenUnmounted(session);
  }

  static void _removeEntry() {
    _entry?.remove();
    _entry = null;
    _session = null;
    _opening = false;
  }

  /// Player screen se hatne ke baad hi controller band karna safe hai.
  static void _disposeWhenUnmounted(VideoSession session) {
    if (session.playerKey.currentContext == null) {
      session.dispose();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _disposeWhenUnmounted(session),
    );
    WidgetsBinding.instance.scheduleFrame();
  }
}

class _MiniPlayerView extends StatefulWidget {
  const _MiniPlayerView({required this.session});

  final VideoSession session;

  @override
  State<_MiniPlayerView> createState() => _MiniPlayerViewState();
}

class _MiniPlayerViewState extends State<_MiniPlayerView> {
  static const double _margin = 12;

  /// Home ke bottom bar ke upar dikhe.
  static const double _bottomGap = 90;

  Offset? _position;

  YoutubePlayerController get _controller => widget.session.controller;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth * 0.55).clamp(200.0, 320.0);
        final height = width * 9 / 16;
        final maxX = (constraints.maxWidth - width - _margin).clamp(
          0.0,
          double.infinity,
        );
        final maxY = (constraints.maxHeight - keyboard - height - _margin)
            .clamp(0.0, double.infinity);
        final position =
            _position ??
            Offset(maxX, constraints.maxHeight - height - _bottomGap);
        final x = position.dx.clamp(0.0, maxX);
        final y = position.dy.clamp(0.0, maxY);

        return Stack(
          children: [
            Positioned(
              left: x,
              top: y,
              width: width,
              height: height,
              child: Material(
                color: Colors.black,
                elevation: 8,
                borderRadius: BorderRadius.circular(10),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    widget.session.buildPlayer(mini: true),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: MiniPlayer.open,
                      onPanUpdate: (details) => setState(() {
                        _position = Offset(
                          (x + details.delta.dx).clamp(0.0, maxX),
                          (y + details.delta.dy).clamp(0.0, maxY),
                        );
                      }),
                      child: ValueListenableBuilder<YoutubePlayerValue>(
                        valueListenable: _controller,
                        builder: (context, value, _) => _buildControls(value),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildControls(YoutubePlayerValue value) {
    final total = value.metaData.duration.inMilliseconds;
    final playing = value.isPlaying && value.playerState != PlayerState.ended;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!playing)
          Image.network(
            YoutubePlayer.getThumbnail(
              videoId: _controller.initialVideoId,
              webp: false,
            ),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(color: Colors.black),
          ),
        Align(
          alignment: Alignment.topLeft,
          child: _button(
            icon: playing ? Icons.pause : Icons.play_arrow,
            onTap: playing ? _controller.pause : _controller.play,
          ),
        ),
        Align(
          alignment: Alignment.topRight,
          child: _button(icon: Icons.close, onTap: MiniPlayer.close),
        ),
        if (total > 0)
          Align(
            alignment: Alignment.bottomCenter,
            child: LinearProgressIndicator(
              value: (value.position.inMilliseconds / total).clamp(0.0, 1.0),
              minHeight: 3,
              color: Colors.red,
              backgroundColor: Colors.white30,
            ),
          ),
      ],
    );
  }

  Widget _button({required IconData icon, required VoidCallback onTap}) {
    return IconButton(
      onPressed: onTap,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 44, height: 44),
      icon: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.black45,
          shape: BoxShape.circle,
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}
