// import 'package:eduma_app/config/utils/YoutubeHelper.dart';
// import 'package:flutter/gestures.dart';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:youtube_player_flutter/youtube_player_flutter.dart';

// /// Purana [YoutubePlayer] hi hai, bas upar Caption language / CC / Quality / Zoom ke
// /// button aur pinch zoom add kiya hai.
// ///
// /// YoutubePlayer ko extend isliye kiya hai kyunki fullscreen me
// /// YoutubePlayerBuilder sirf `player` dikhata hai. Isse button aur zoom
// /// portrait aur fullscreen dono me chalte hain.
// class CourseVideoPlayer extends YoutubePlayer {
//   const CourseVideoPlayer({
//     super.key,
//     required super.controller,
//     required this.helper,
//     this.mini = false,
//     super.showVideoProgressIndicator,
//     super.progressColors,
//     super.onReady,
//   });

//   final YoutubeHelper helper;

//   /// Mini player me bade button, double tap aur zoom nahi chahiye.
//   final bool mini;

//   @override
//   State<YoutubePlayer> createState() => _CourseVideoPlayerState();
// }

// class _CourseVideoPlayerState extends State<YoutubePlayer> {
//   YoutubeHelper get _helper => (widget as CourseVideoPlayer).helper;

//   double _startScale = 1;
//   Offset _startOffset = Offset.zero;
//   Offset _startFocal = Offset.zero;

//   @override
//   Widget build(BuildContext context) {
//     final mini = (widget as CourseVideoPlayer).mini;
//     return Stack(
//       fit: StackFit.passthrough,
//       children: [
//         YoutubePlayer(
//           controller: widget.controller,
//           showVideoProgressIndicator: widget.showVideoProgressIndicator,
//           progressColors: widget.progressColors,
//           onReady: widget.onReady,
//           thumbnail: _buildThumbnail(),
//           topActions: mini
//               ? const [SizedBox.shrink()]
//               : [const Spacer(), _buildButtons()],
//           bottomActions: mini ? const [SizedBox.shrink()] : null,
//         ),
//         if (!mini) ...[
//           Positioned.fill(child: _buildDoubleTapLayer()),
//           Positioned.fill(
//             child: LayoutBuilder(
//               builder: (context, constraints) =>
//                   _buildZoomLayer(constraints.biggest),
//             ),
//           ),
//           Positioned.fill(child: _buildMessage()),
//         ],
//       ],
//     );
//   }

//   /// Pause par thumbnail video ko dhak deta hai. Zoom ke time use hata dete
//   /// hain taaki student paused board ko zoom karke padh sake.
//   Widget _buildThumbnail() {
//     final videoId = widget.controller.initialVideoId;
//     return ValueListenableBuilder<double>(
//       valueListenable: _helper.zoomScale,
//       builder: (context, scale, child) =>
//           scale > 1 ? const SizedBox.shrink() : child!,
//       child: Image.network(
//         YoutubePlayer.getThumbnail(videoId: videoId),
//         fit: BoxFit.cover,
//         errorBuilder: (_, _, _) => Image.network(
//           YoutubePlayer.getThumbnail(videoId: videoId, webp: false),
//           fit: BoxFit.cover,
//           errorBuilder: (_, _, _) => Container(color: Colors.black),
//         ),
//       ),
//     );
//   }

//   // ---------------- Buttons ----------------

//   Widget _buildButtons() {
//     return ValueListenableBuilder<bool>(
//       valueListenable: _helper.controlsVisible,
//       // Controls chhupe hon to button bhi tap na lein.
//       builder: (context, visible, child) =>
//           IgnorePointer(ignoring: !visible, child: child),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           ValueListenableBuilder<CourseCaptionMode>(
//             valueListenable: _helper.captionMode,
//             builder: (context, mode, _) => Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 _languageButton(mode != CourseCaptionMode.off),
//                 const SizedBox(width: 4),
//                 _button(
//                   icon: mode == CourseCaptionMode.off
//                       ? Icons.closed_caption_off
//                       : Icons.closed_caption,
//                   tooltip: 'Captions',
//                   active: mode != CourseCaptionMode.off,
//                   onTap: _helper.toggleCaptions,
//                 ),
//               ],
//             ),
//           ),
//           _button(
//             icon: Icons.settings,
//             tooltip: 'Video quality',
//             onTap: _openQualitySheet,
//           ),
//           ValueListenableBuilder<double>(
//             valueListenable: _helper.zoomScale,
//             builder: (context, scale, _) => _button(
//               icon: Icons.zoom_in,
//               tooltip: 'Zoom',
//               active: scale > 1,
//               onTap: _helper.nextZoomStep,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _button({
//     required IconData icon,
//     required String tooltip,
//     required VoidCallback onTap,
//     bool active = false,
//   }) {
//     return IconButton(
//       onPressed: onTap,
//       tooltip: tooltip,
//       padding: EdgeInsets.zero,
//       constraints: const BoxConstraints.tightFor(width: 40, height: 40),
//       icon: Icon(icon, size: 24, color: active ? Colors.red : Colors.white),
//     );
//   }

//   /// Caption ki chuni hui language dikhata hai, tap karne par list khulti hai.
//   Widget _languageButton(bool active) {
//     return Tooltip(
//       message: 'Caption language',
//       child: InkWell(
//         onTap: _openCaptionSheet,
//         borderRadius: BorderRadius.circular(20),
//         child: SizedBox(
//           height: 40,
//           child: Center(
//             widthFactor: 1,
//             child: Container(
//               padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
//               decoration: BoxDecoration(
//                 color: active ? Colors.red : Colors.black45,
//                 borderRadius: BorderRadius.circular(20),
//                 border: Border.all(color: active ? Colors.red : Colors.white),
//               ),
//               child: Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   ValueListenableBuilder<CourseCaptionMode>(
//                     valueListenable: _helper.captionLanguage,
//                     builder: (context, language, _) => Text(
//                       language.label,
//                       style: GoogleFonts.inter(
//                         color: Colors.white,
//                         fontSize: 12,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ),
//                   const Icon(
//                     Icons.arrow_drop_down,
//                     color: Colors.white,
//                     size: 18,
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   // ---------------- Double tap: 10 second aage / peeche ----------------

//   /// Player ke andar hai isliye portrait aur fullscreen dono me chalta hai.
//   Widget _buildDoubleTapLayer() {
//     return Stack(
//       children: [
//         Positioned.fill(
//           child: ValueListenableBuilder<bool>(
//             valueListenable: _helper.controlsVisible,
//             // Upar ke buttons aur neeche ki seek bar ko chhod dete hain.
//             builder: (context, visible, child) => Padding(
//               padding: visible
//                   ? const EdgeInsets.only(top: 56, bottom: 48)
//                   : EdgeInsets.zero,
//               child: child,
//             ),
//             child: Row(
//               children: [
//                 Expanded(flex: 2, child: _doubleTapArea(-10)),
//                 const Spacer(),
//                 Expanded(flex: 2, child: _doubleTapArea(10)),
//               ],
//             ),
//           ),
//         ),
//         Positioned.fill(
//           child: IgnorePointer(
//             child: ValueListenableBuilder<int>(
//               valueListenable: _helper.seekFeedback,
//               builder: (context, seconds, _) => seconds == 0
//                   ? const SizedBox.shrink()
//                   : _seekIndicator(seconds),
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _doubleTapArea(int seconds) {
//     return GestureDetector(
//       behavior: HitTestBehavior.translucent,
//       onDoubleTap: () => _helper.seekRelative(seconds),
//     );
//   }

//   Widget _seekIndicator(int seconds) {
//     final forward = seconds > 0;
//     return Align(
//       alignment: forward ? Alignment.centerRight : Alignment.centerLeft,
//       child: FractionallySizedBox(
//         widthFactor: 0.36,
//         heightFactor: 1,
//         child: DecoratedBox(
//           decoration: BoxDecoration(
//             color: Colors.white24,
//             borderRadius: forward
//                 ? const BorderRadius.horizontal(left: Radius.circular(200))
//                 : const BorderRadius.horizontal(right: Radius.circular(200)),
//           ),
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(
//                 forward ? Icons.fast_forward : Icons.fast_rewind,
//                 color: Colors.white,
//                 size: 28,
//               ),
//               const SizedBox(height: 4),
//               Text(
//                 '${seconds.abs()} seconds',
//                 style: GoogleFonts.inter(color: Colors.white, fontSize: 12),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   // ---------------- Quality ----------------

//   void _openQualitySheet() {
//     _helper.refreshState();
//     _openSheet(_QualitySheet(helper: _helper));
//   }

//   void _openCaptionSheet() => _openSheet(_CaptionSheet(helper: _helper));

//   void _openSheet(Widget sheet) {
//     showModalBottomSheet<void>(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.white,
//       constraints: BoxConstraints(
//         maxWidth: 480,
//         maxHeight: MediaQuery.sizeOf(context).height * 0.75,
//       ),
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
//       ),
//       builder: (_) => sheet,
//     );
//   }

//   // ---------------- Zoom ----------------

//   Widget _buildZoomLayer(Size size) {
//     return RawGestureDetector(
//       // translucent: ek ungli ka tap neeche ke play/pause aur buttons ko milta hai.
//       behavior: HitTestBehavior.translucent,
//       gestures: {
//         _ZoomGestureRecognizer:
//             GestureRecognizerFactoryWithHandlers<_ZoomGestureRecognizer>(
//               () => _ZoomGestureRecognizer(debugOwner: this),
//               (recognizer) {
//                 recognizer
//                   ..canPan = ((position) => _canPan(position, size))
//                   ..onStart = _onZoomStart
//                   ..onUpdate = ((details) => _onZoomUpdate(details, size))
//                   ..onEnd = _onZoomEnd;
//               },
//             ),
//       },
//     );
//   }

//   /// Zoom hone par ek ungli se video khiskta hai. Seek bar wali jagah chhod
//   /// dete hain taaki seek bar pehle jaisa chale.
//   bool _canPan(Offset position, Size size) {
//     if (_helper.zoomScale.value <= 1) return false;
//     final onSeekBar =
//         _helper.controlsVisible.value && position.dy > size.height - 48;
//     return !onSeekBar;
//   }

//   void _onZoomStart(ScaleStartDetails details) {
//     _startScale = _helper.zoomScale.value;
//     _startOffset = _helper.zoomOffset;
//     _startFocal = details.localFocalPoint;
//   }

//   void _onZoomUpdate(ScaleUpdateDetails details, Size size) {
//     if (size.isEmpty) return;
//     final scale = (_startScale * details.scale)
//         .clamp(1.0, YoutubeHelper.maxZoom)
//         .toDouble();

//     // Ungliyon ke neeche ka point wahi rahe, uske hisaab se pan nikalte hain.
//     Offset fromCenter(Offset point) =>
//         Offset(point.dx / size.width - 0.5, point.dy / size.height - 0.5);
//     final point = (fromCenter(_startFocal) - _startOffset) / _startScale;
//     _helper.setZoom(scale, fromCenter(details.localFocalPoint) - point * scale);
//     if (details.pointerCount > 1) _helper.showZoomMessage();
//   }

//   void _onZoomEnd(ScaleEndDetails details) {
//     if (_helper.zoomScale.value < 1.05) _helper.setZoom(1, Offset.zero);
//   }

//   Widget _buildMessage() {
//     return IgnorePointer(
//       child: ValueListenableBuilder<String?>(
//         valueListenable: _helper.message,
//         builder: (context, text, _) {
//           if (text == null) return const SizedBox.shrink();
//           // Upar left me, taaki pause button aur baaki buttons par na aaye.
//           return Align(
//             alignment: Alignment.topLeft,
//             child: Container(
//               margin: const EdgeInsets.only(left: 8, top: 12),
//               constraints: const BoxConstraints(maxWidth: 130),
//               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//               decoration: BoxDecoration(
//                 color: Colors.black87,
//                 borderRadius: BorderRadius.circular(16),
//               ),
//               child: Text(
//                 text,
//                 style: GoogleFonts.inter(color: Colors.white, fontSize: 11),
//               ),
//             ),
//           );
//         },
//       ),
//     );
//   }
// }

// /// YouTube jaisi caption list: Off, Auto, Hindi, English.
// class _CaptionSheet extends StatelessWidget {
//   const _CaptionSheet({required this.helper});

//   final YoutubeHelper helper;

//   String? _hint(CourseCaptionMode mode) {
//     if (mode == CourseCaptionMode.auto) return 'Same language as the video';
//     return helper.isAutoTranslated(mode) ? 'Auto-translated' : null;
//   }

//   @override
//   Widget build(BuildContext context) {
//     return SafeArea(
//       child: ListenableBuilder(
//         listenable: Listenable.merge([
//           helper.captionMode,
//           helper.captionTracks,
//         ]),
//         builder: (context, _) => ListView(
//           shrinkWrap: true,
//           padding: const EdgeInsets.symmetric(vertical: 12),
//           children: [
//             Padding(
//               padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
//               child: Text(
//                 'Captions',
//                 style: GoogleFonts.inter(
//                   fontSize: 15,
//                   fontWeight: FontWeight.bold,
//                   color: Colors.black,
//                 ),
//               ),
//             ),
//             for (final mode in CourseCaptionMode.values)
//               ListTile(
//                 dense: true,
//                 leading: Icon(
//                   Icons.check,
//                   color: mode == helper.captionMode.value
//                       ? const Color(0xFF001E6C)
//                       : Colors.transparent,
//                 ),
//                 title: Text(
//                   mode.label,
//                   style: GoogleFonts.inter(fontSize: 14, color: Colors.black),
//                 ),
//                 subtitle: _hint(mode) == null
//                     ? null
//                     : Text(
//                         _hint(mode)!,
//                         style: GoogleFonts.inter(
//                           fontSize: 12,
//                           color: Colors.grey,
//                         ),
//                       ),
//                 onTap: () {
//                   helper.setCaptionMode(mode);
//                   Navigator.pop(context);
//                 },
//               ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// /// YouTube jaisi quality list.
// class _QualitySheet extends StatelessWidget {
//   const _QualitySheet({required this.helper});

//   final YoutubeHelper helper;

//   static bool _isFullHd(String quality) =>
//       quality == 'highres' || (quality.startsWith('hd') && quality != 'hd720');

//   String _label(String quality) =>
//       YoutubeHelper.qualityLabels[quality] ?? quality;

//   @override
//   Widget build(BuildContext context) {
//     return SafeArea(
//       child: ListenableBuilder(
//         listenable: Listenable.merge([
//           helper.qualityLevels,
//           helper.selectedQuality,
//           helper.playingQuality,
//         ]),
//         builder: (context, _) {
//           final playing = helper.playingQuality.value;
//           final selected = helper.selectedQuality.value;
//           final levels = [
//             'auto',
//             ...helper.qualityLevels.value.where((level) => level != 'auto'),
//           ];
//           return ListView(
//             shrinkWrap: true,
//             padding: const EdgeInsets.symmetric(vertical: 12),
//             children: [
//               Padding(
//                 padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
//                 child: Text(
//                   playing.isEmpty
//                       ? 'Quality'
//                       : 'Quality  •  Now playing ${_label(playing)}',
//                   style: GoogleFonts.inter(
//                     fontSize: 15,
//                     fontWeight: FontWeight.bold,
//                     color: Colors.black,
//                   ),
//                 ),
//               ),
//               for (final level in levels)
//                 ListTile(
//                   dense: true,
//                   leading: Icon(
//                     Icons.check,
//                     color: level == selected
//                         ? const Color(0xFF001E6C)
//                         : Colors.transparent,
//                   ),
//                   title: Text(
//                     _label(level),
//                     style: GoogleFonts.inter(fontSize: 14, color: Colors.black),
//                   ),
//                   onTap: () {
//                     helper.setQuality(level);
//                     Navigator.pop(context);
//                   },
//                 ),
//               if (levels.length > 1 && !levels.any(_isFullHd))
//                 Padding(
//                   padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
//                   child: Text(
//                     'Highest quality available for this video: ${_label(levels[1])}',
//                     style: GoogleFonts.inter(fontSize: 13, color: Colors.grey),
//                   ),
//                 ),
//               if (levels.length == 1)
//                 Padding(
//                   padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
//                   child: Text(
//                     'Play the video to see more quality options.',
//                     style: GoogleFonts.inter(fontSize: 13, color: Colors.grey),
//                   ),
//                 ),
//             ],
//           );
//         },
//       ),
//     );
//   }
// }

// /// Do ungli lagte hi (ya zoom ke baad ek ungli khiskate hi) gesture le leta
// /// hai, warna tap / drag seek / double tap pehle jaise chalte rahte hain.
// class _ZoomGestureRecognizer extends ScaleGestureRecognizer {
//   _ZoomGestureRecognizer({super.debugOwner});

//   static const double _panSlop = 8;

//   bool Function(Offset localPosition) canPan = (_) => false;

//   Offset _downPosition = Offset.zero;
//   bool _panAllowed = false;

//   @override
//   void handleEvent(PointerEvent event) {
//     super.handleEvent(event);
//     if (event is PointerDownEvent) {
//       if (pointerCount >= 2) {
//         resolve(GestureDisposition.accepted);
//       } else {
//         _downPosition = event.position;
//         _panAllowed = canPan(event.localPosition);
//       }
//     } else if (event is PointerMoveEvent &&
//         pointerCount == 1 &&
//         _panAllowed &&
//         (event.position - _downPosition).distance > _panSlop) {
//       resolve(GestureDisposition.accepted);
//     }
//   }
// }

import 'package:eduma_app/config/utils/YoutubeHelper.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

/// Purana [YoutubePlayer] hi hai, bas upar Caption language / CC / Quality / Zoom ke
/// button aur pinch zoom add kiya hai.
///
/// YoutubePlayer ko extend isliye kiya hai kyunki fullscreen me
/// YoutubePlayerBuilder sirf `player` dikhata hai. Isse button aur zoom
/// portrait aur fullscreen dono me chalte hain.
class CourseVideoPlayer extends YoutubePlayer {
  const CourseVideoPlayer({
    super.key,
    required super.controller,
    required this.helper,
    this.mini = false,
    super.showVideoProgressIndicator,
    super.progressColors,
    super.onReady,
  });

  final YoutubeHelper helper;

  /// Mini player me bade button, double tap aur zoom nahi chahiye.
  final bool mini;

  @override
  State<YoutubePlayer> createState() => _CourseVideoPlayerState();
}

class _CourseVideoPlayerState extends State<YoutubePlayer> {
  YoutubeHelper get _helper => (widget as CourseVideoPlayer).helper;

  double _startScale = 1;
  Offset _startOffset = Offset.zero;
  Offset _startFocal = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final mini = (widget as CourseVideoPlayer).mini;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        YoutubePlayer(
          controller: widget.controller,
          showVideoProgressIndicator: widget.showVideoProgressIndicator,
          progressColors: widget.progressColors,
          onReady: widget.onReady,
          thumbnail: _buildThumbnail(),
          topActions: mini
              ? const [SizedBox.shrink()]
              : [const Spacer(), _buildButtons()],
          bottomActions: mini ? const [SizedBox.shrink()] : null,
        ),
        if (!mini) ...[
          Positioned.fill(child: _buildDoubleTapLayer()),
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) =>
                  _buildZoomLayer(constraints.biggest),
            ),
          ),
          Positioned.fill(child: _buildMessage()),
        ],
      ],
    );
  }

  /// Pause par thumbnail video ko dhak deta hai. Zoom ke time use hata dete
  /// hain taaki student paused board ko zoom karke padh sake.
  Widget _buildThumbnail() {
    final videoId = widget.controller.initialVideoId;
    return ValueListenableBuilder<double>(
      valueListenable: _helper.zoomScale,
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
      valueListenable: _helper.controlsVisible,
      // Controls chhupe hon to button bhi tap na lein.
      builder: (context, visible, child) =>
          IgnorePointer(ignoring: !visible, child: child),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<CourseCaptionMode>(
            valueListenable: _helper.captionMode,
            builder: (context, mode, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _languageButton(mode != CourseCaptionMode.off),
                const SizedBox(width: 4),
                _button(
                  icon: mode == CourseCaptionMode.off
                      ? Icons.closed_caption_off
                      : Icons.closed_caption,
                  tooltip: 'Captions',
                  active: mode != CourseCaptionMode.off,
                  onTap: _helper.toggleCaptions,
                ),
              ],
            ),
          ),
          ValueListenableBuilder<CourseSound>(
            valueListenable: _helper.sound,
            builder: (context, sound, _) => _button(
              icon: Icons.record_voice_over,
              tooltip: 'Sound language',
              active: sound != CourseSound.original,
              onTap: _openSoundSheet,
            ),
          ),
          _button(
            icon: Icons.settings,
            tooltip: 'Video quality',
            onTap: _openQualitySheet,
          ),
          ValueListenableBuilder<double>(
            valueListenable: _helper.zoomScale,
            builder: (context, scale, _) => _button(
              icon: Icons.zoom_in,
              tooltip: 'Zoom',
              active: scale > 1,
              onTap: _helper.nextZoomStep,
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
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      icon: Icon(icon, size: 24, color: active ? Colors.red : Colors.white),
    );
  }

  /// Caption ki chuni hui language dikhata hai, tap karne par list khulti hai.
  Widget _languageButton(bool active) {
    return Tooltip(
      message: 'Caption language',
      child: InkWell(
        onTap: _openCaptionSheet,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 40,
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
              decoration: BoxDecoration(
                color: active ? Colors.red : Colors.black45,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: active ? Colors.red : Colors.white),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListenableBuilder(
                    listenable: Listenable.merge([
                      _helper.captionLanguage,
                      _helper.videoLanguage,
                    ]),
                    builder: (context, _) => Text(
                      _helper.captionLabel(_helper.captionLanguage.value),
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_drop_down,
                    color: Colors.white,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------- Double tap: 10 second aage / peeche ----------------

  /// Player ke andar hai isliye portrait aur fullscreen dono me chalta hai.
  Widget _buildDoubleTapLayer() {
    return Stack(
      children: [
        Positioned.fill(
          child: ValueListenableBuilder<bool>(
            valueListenable: _helper.controlsVisible,
            // Upar ke buttons aur neeche ki seek bar ko chhod dete hain.
            builder: (context, visible, child) => Padding(
              padding: visible
                  ? const EdgeInsets.only(top: 56, bottom: 48)
                  : EdgeInsets.zero,
              child: child,
            ),
            child: Row(
              children: [
                Expanded(flex: 2, child: _doubleTapArea(-10)),
                const Spacer(),
                Expanded(flex: 2, child: _doubleTapArea(10)),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ValueListenableBuilder<int>(
              valueListenable: _helper.seekFeedback,
              builder: (context, seconds, _) => seconds == 0
                  ? const SizedBox.shrink()
                  : _seekIndicator(seconds),
            ),
          ),
        ),
      ],
    );
  }

  Widget _doubleTapArea(int seconds) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onDoubleTap: () => _helper.seekRelative(seconds),
    );
  }

  Widget _seekIndicator(int seconds) {
    final forward = seconds > 0;
    return Align(
      alignment: forward ? Alignment.centerRight : Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: 0.36,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white24,
            borderRadius: forward
                ? const BorderRadius.horizontal(left: Radius.circular(200))
                : const BorderRadius.horizontal(right: Radius.circular(200)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                forward ? Icons.fast_forward : Icons.fast_rewind,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(height: 4),
              Text(
                '${seconds.abs()} seconds',
                style: GoogleFonts.inter(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- Quality ----------------

  void _openQualitySheet() {
    _helper.refreshState();
    _openSheet(_QualitySheet(helper: _helper));
  }

  void _openSoundSheet() {
    _helper.refreshState();
    _openSheet(_SoundSheet(helper: _helper));
  }

  void _openCaptionSheet() => _openSheet(_CaptionSheet(helper: _helper));

  void _openSheet(Widget sheet) {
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
      builder: (_) => sheet,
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
    if (_helper.zoomScale.value <= 1) return false;
    final onSeekBar =
        _helper.controlsVisible.value && position.dy > size.height - 48;
    return !onSeekBar;
  }

  void _onZoomStart(ScaleStartDetails details) {
    _startScale = _helper.zoomScale.value;
    _startOffset = _helper.zoomOffset;
    _startFocal = details.localFocalPoint;
  }

  void _onZoomUpdate(ScaleUpdateDetails details, Size size) {
    if (size.isEmpty) return;
    final scale = (_startScale * details.scale)
        .clamp(1.0, YoutubeHelper.maxZoom)
        .toDouble();

    // Ungliyon ke neeche ka point wahi rahe, uske hisaab se pan nikalte hain.
    Offset fromCenter(Offset point) =>
        Offset(point.dx / size.width - 0.5, point.dy / size.height - 0.5);
    final point = (fromCenter(_startFocal) - _startOffset) / _startScale;
    _helper.setZoom(scale, fromCenter(details.localFocalPoint) - point * scale);
    if (details.pointerCount > 1) _helper.showZoomMessage();
  }

  void _onZoomEnd(ScaleEndDetails details) {
    if (_helper.zoomScale.value < 1.05) _helper.setZoom(1, Offset.zero);
  }

  Widget _buildMessage() {
    return IgnorePointer(
      child: ValueListenableBuilder<String?>(
        valueListenable: _helper.message,
        builder: (context, text, _) {
          if (text == null) return const SizedBox.shrink();
          // Upar left me, taaki pause button aur baaki buttons par na aaye.
          return Align(
            alignment: Alignment.topLeft,
            child: Container(
              margin: const EdgeInsets.only(left: 8, top: 54),
              constraints: const BoxConstraints(maxWidth: 130),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                text,
                style: GoogleFonts.inter(color: Colors.white, fontSize: 11),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// YouTube ke "Audio track" jaisi list: Original, Hindi, English.
class _SoundSheet extends StatelessWidget {
  const _SoundSheet({required this.helper});

  final YoutubeHelper helper;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([
          helper.sound,
          helper.soundLanguages,
          helper.soundChecked,
          helper.videoLanguage,
        ]),
        builder: (context, _) => ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'Sound',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
            for (final sound in helper.soundOptions) _tile(context, sound),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, CourseSound sound) {
    final available = helper.isSoundAvailable(sound);
    return ListTile(
      dense: true,
      enabled: available,
      leading: Icon(
        Icons.check,
        color: helper.isSoundSelected(sound)
            ? const Color(0xFF001E6C)
            : Colors.transparent,
      ),
      title: Text(
        helper.soundLabel(sound),
        style: GoogleFonts.inter(
          fontSize: 14,
          color: available ? Colors.black : Colors.grey,
        ),
      ),
      subtitle: available
          ? null
          : Text(
              helper.soundChecked.value
                  ? 'Not available for this video'
                  : 'Checking...',
              style: GoogleFonts.inter(fontSize: 12, color: Colors.grey),
            ),
      onTap: () {
        helper.setSound(sound);
        Navigator.pop(context);
      },
    );
  }
}

/// YouTube jaisi caption list: Off, Auto, Hindi, English.
class _CaptionSheet extends StatelessWidget {
  const _CaptionSheet({required this.helper});

  final YoutubeHelper helper;

  String? _hint(CourseCaptionMode mode) {
    if (mode == CourseCaptionMode.auto) return 'Same language as the video';
    return helper.isAutoTranslated(mode) ? 'Auto-translated' : null;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([
          helper.captionMode,
          helper.captionTracks,
          helper.videoLanguage,
        ]),
        builder: (context, _) => ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'Captions',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
            for (final mode in helper.captionOptions)
              ListTile(
                dense: true,
                leading: Icon(
                  Icons.check,
                  color: helper.isCaptionSelected(mode)
                      ? const Color(0xFF001E6C)
                      : Colors.transparent,
                ),
                title: Text(
                  helper.captionLabel(mode),
                  style: GoogleFonts.inter(fontSize: 14, color: Colors.black),
                ),
                subtitle: _hint(mode) == null
                    ? null
                    : Text(
                        _hint(mode)!,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                onTap: () {
                  helper.setCaptionMode(mode);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// YouTube jaisi quality list.
class _QualitySheet extends StatelessWidget {
  const _QualitySheet({required this.helper});

  final YoutubeHelper helper;

  static bool _isFullHd(String quality) =>
      quality == 'highres' || (quality.startsWith('hd') && quality != 'hd720');

  String _label(String quality) =>
      YoutubeHelper.qualityLabels[quality] ?? quality;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([
          helper.qualityLevels,
          helper.selectedQuality,
          helper.playingQuality,
        ]),
        builder: (context, _) {
          final playing = helper.playingQuality.value;
          final selected = helper.selectedQuality.value;
          final levels = [
            'auto',
            ...helper.qualityLevels.value.where((level) => level != 'auto'),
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
                    helper.setQuality(level);
                    Navigator.pop(context);
                  },
                ),
              if (levels.length > 1 && !levels.any(_isFullHd))
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(
                    'Highest quality available for this video: ${_label(levels[1])}',
                    style: GoogleFonts.inter(fontSize: 13, color: Colors.grey),
                  ),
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
