import 'package:eduma_app/config/utils/CoursePlayerBridge.dart'
    hide CoursePlayerBridge, CourseCaptionMode;
import 'package:eduma_app/config/utils/coursePlayerBridge.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

/// Purana [YoutubePlayer] hi hai, bas upar CC / English / Quality / Zoom ke
/// button aur pinch zoom add kiya hai.
///
/// YoutubePlayer ko extend isliye kiya hai kyunki fullscreen me
/// YoutubePlayerBuilder sirf `player` dikhata hai. Isse button aur zoom
/// portrait aur fullscreen dono me chalte hain.
class CoursePlayer extends YoutubePlayer {
  const CoursePlayer({
    super.key,
    required super.controller,
    required this.bridge,
    super.showVideoProgressIndicator,
    super.progressColors,
    super.onReady,
  });

  final CoursePlayerBridge bridge;

  @override
  State<YoutubePlayer> createState() => _CoursePlayerState();
}

class _CoursePlayerState extends State<YoutubePlayer> {
  CoursePlayerBridge get _bridge => (widget as CoursePlayer).bridge;

  double _startScale = 1;
  Offset _startOffset = Offset.zero;
  Offset _startFocal = Offset.zero;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        YoutubePlayer(
          controller: widget.controller,
          showVideoProgressIndicator: widget.showVideoProgressIndicator,
          progressColors: widget.progressColors,
          onReady: widget.onReady,
          thumbnail: _buildThumbnail(),
          topActions: [const Spacer(), _buildButtons()],
        ),
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) =>
                _buildZoomLayer(constraints.biggest),
          ),
        ),
        Positioned.fill(child: _buildMessage()),
      ],
    );
  }

  /// Pause par thumbnail video ko dhak deta hai. Zoom ke time use hata dete
  /// hain taaki student paused board ko zoom karke padh sake.
  Widget _buildThumbnail() {
    final videoId = widget.controller.initialVideoId;
    return ValueListenableBuilder<double>(
      valueListenable: _bridge.zoomScale,
      builder: (context, scale, child) =>
          scale > 1 ? const SizedBox.shrink() : child!,
      child: Image.network(
        YoutubePlayer.getThumbnail(videoId: videoId),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Image.network(
          YoutubePlayer.getThumbnail(videoId: videoId, webp: false),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(color: Colors.black),
        ),
      ),
    );
  }

  // ---------------- Buttons ----------------

  Widget _buildButtons() {
    return ValueListenableBuilder<bool>(
      valueListenable: _bridge.controlsVisible,
      // Controls chhupe hon to button bhi tap na lein.
      builder: (context, visible, child) =>
          IgnorePointer(ignoring: !visible, child: child),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<CourseCaptionMode>(
            valueListenable: _bridge.captionMode,
            builder: (context, mode, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _button(
                  icon: mode == CourseCaptionMode.off
                      ? Icons.closed_caption_off
                      : Icons.closed_caption,
                  tooltip: 'Captions',
                  active: mode != CourseCaptionMode.off,
                  onTap: _bridge.toggleCaptions,
                ),
                _button(
                  icon: Icons.translate,
                  tooltip: 'Translate to English',
                  active: mode == CourseCaptionMode.english,
                  onTap: _bridge.toggleEnglish,
                ),
              ],
            ),
          ),
          _button(
            icon: Icons.settings,
            tooltip: 'Video quality',
            onTap: _openQualitySheet,
          ),
          ValueListenableBuilder<double>(
            valueListenable: _bridge.zoomScale,
            builder: (context, scale, _) => _button(
              icon: Icons.zoom_in,
              tooltip: 'Zoom',
              active: scale > 1,
              onTap: _bridge.nextZoomStep,
            ),
          ),
        ],
      ),
    );
  }

  Widget _button({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 24, color: active ? Colors.red : Colors.white),
    );
  }

  // ---------------- Quality ----------------

  void _openQualitySheet() {
    _bridge.refreshState();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      constraints: BoxConstraints(
        maxWidth: 480,
        maxHeight: MediaQuery.sizeOf(context).height * 0.75,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _QualitySheet(bridge: _bridge),
    );
  }

  // ---------------- Zoom ----------------

  Widget _buildZoomLayer(Size size) {
    return RawGestureDetector(
      // translucent: ek ungli ka tap neeche ke play/pause aur buttons ko milta hai.
      behavior: HitTestBehavior.translucent,
      gestures: {
        _ZoomGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<_ZoomGestureRecognizer>(
              () => _ZoomGestureRecognizer(debugOwner: this),
              (recognizer) {
                recognizer
                  ..canPan = ((position) => _canPan(position, size))
                  ..onStart = _onZoomStart
                  ..onUpdate = ((details) => _onZoomUpdate(details, size))
                  ..onEnd = _onZoomEnd;
              },
            ),
      },
    );
  }

  /// Zoom hone par ek ungli se video khiskta hai. Seek bar wali jagah chhod
  /// dete hain taaki seek bar pehle jaisa chale.
  bool _canPan(Offset position, Size size) {
    if (_bridge.zoomScale.value <= 1) return false;
    final onSeekBar =
        _bridge.controlsVisible.value && position.dy > size.height - 48;
    return !onSeekBar;
  }

  void _onZoomStart(ScaleStartDetails details) {
    _startScale = _bridge.zoomScale.value;
    _startOffset = _bridge.zoomOffset;
    _startFocal = details.localFocalPoint;
  }

  void _onZoomUpdate(ScaleUpdateDetails details, Size size) {
    if (size.isEmpty) return;
    final scale = (_startScale * details.scale)
        .clamp(1.0, CoursePlayerBridge.maxZoom)
        .toDouble();

    // Ungliyon ke neeche ka point wahi rahe, uske hisaab se pan nikalte hain.
    Offset fromCenter(Offset point) =>
        Offset(point.dx / size.width - 0.5, point.dy / size.height - 0.5);
    final point = (fromCenter(_startFocal) - _startOffset) / _startScale;
    _bridge.setZoom(scale, fromCenter(details.localFocalPoint) - point * scale);
    if (details.pointerCount > 1) _bridge.showZoomMessage();
  }

  void _onZoomEnd(ScaleEndDetails details) {
    if (_bridge.zoomScale.value < 1.05) _bridge.setZoom(1, Offset.zero);
  }

  Widget _buildMessage() {
    return IgnorePointer(
      child: ValueListenableBuilder<String?>(
        valueListenable: _bridge.message,
        builder: (context, text, _) {
          if (text == null) return const SizedBox.shrink();
          return Align(
            alignment: const Alignment(0, -0.5),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                text,
                style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// YouTube jaisi quality list.
class _QualitySheet extends StatelessWidget {
  const _QualitySheet({required this.bridge});

  final CoursePlayerBridge bridge;

  String _label(String quality) =>
      CoursePlayerBridge.qualityLabels[quality] ?? quality;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([
          bridge.qualityLevels,
          bridge.selectedQuality,
          bridge.playingQuality,
        ]),
        builder: (context, _) {
          final playing = bridge.playingQuality.value;
          final selected = bridge.selectedQuality.value;
          final levels = [
            'auto',
            ...bridge.qualityLevels.value.where((level) => level != 'auto'),
          ];
          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 12),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text(
                  playing.isEmpty
                      ? 'Quality'
                      : 'Quality  •  Now playing ${_label(playing)}',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
              for (final level in levels)
                ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.check,
                    color: level == selected
                        ? const Color(0xFF001E6C)
                        : Colors.transparent,
                  ),
                  title: Text(
                    _label(level),
                    style: GoogleFonts.inter(fontSize: 14, color: Colors.black),
                  ),
                  onTap: () {
                    bridge.setQuality(level);
                    Navigator.pop(context);
                  },
                ),
              if (levels.length == 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(
                    'Play the video to see more quality options.',
                    style: GoogleFonts.inter(fontSize: 13, color: Colors.grey),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Do ungli lagte hi (ya zoom ke baad ek ungli khiskate hi) gesture le leta
/// hai, warna tap / drag seek / double tap pehle jaise chalte rahte hain.
class _ZoomGestureRecognizer extends ScaleGestureRecognizer {
  _ZoomGestureRecognizer({super.debugOwner});

  static const double _panSlop = 8;

  bool Function(Offset localPosition) canPan = (_) => false;

  Offset _downPosition = Offset.zero;
  bool _panAllowed = false;

  @override
  void handleEvent(PointerEvent event) {
    super.handleEvent(event);
    if (event is PointerDownEvent) {
      if (pointerCount >= 2) {
        resolve(GestureDisposition.accepted);
      } else {
        _downPosition = event.position;
        _panAllowed = canPan(event.localPosition);
      }
    } else if (event is PointerMoveEvent &&
        pointerCount == 1 &&
        _panAllowed &&
        (event.position - _downPosition).distance > _panSlop) {
      resolve(GestureDisposition.accepted);
    }
  }
}
