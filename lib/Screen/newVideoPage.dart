import 'dart:async';
import 'package:eduma_app/Screen/CoursePlayerBridge.widget.dart';
import 'package:eduma_app/config/utils/CoursePlayerBridge.dart' hide CoursePlayerBridge;
import 'package:eduma_app/config/utils/coursePlayerBridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class NewVideoPage extends StatefulWidget {
  final String videoId;

  const NewVideoPage({super.key, required this.videoId});

  @override
  State<NewVideoPage> createState() => _NewVideoPageState();
}

class _NewVideoPageState extends State<NewVideoPage> {
  YoutubePlayerController? _controller;
  CoursePlayerBridge? _bridge;
  DateTime _lastProgressSave = DateTime.fromMillisecondsSinceEpoch(0);
  bool _isPlayerReady = false;
  List<Map<String, dynamic>> _comments = [];
  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializePlayer();
    _loadComments();
  }

  void _initializePlayer() async {
    final box = await Hive.openBox('userBox');
    int savedPosition = box.get('pos_${widget.videoId}', defaultValue: 0);
    final String cleanVideoId =
        YoutubePlayer.convertUrlToId(widget.videoId) ?? widget.videoId;

    _controller = YoutubePlayerController(
      initialVideoId: cleanVideoId,
      flags: YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        startAt: savedPosition,
        disableDragSeek: false,
        loop: false,
        isLive: false,
        forceHD: false,
        enableCaption: true,
        hideControls: false,
        controlsVisibleAtStart: true,
      ),
    )..addListener(_onPlayerStateChange);
    _bridge = CoursePlayerBridge(_controller!);

    if (mounted) {
      setState(() {});
    }
  }

  void _onPlayerStateChange() {
    if (!mounted || _controller == null) return;

    if (_controller!.value.isReady && !_isPlayerReady) {
      setState(() => _isPlayerReady = true);
    }

    // Har 100ms par save karne se video atakta tha, ab 5 second me ek baar.
    // Page band hone par dispose() me final position save hoti hai.
    if (_controller!.value.isPlaying &&
        DateTime.now().difference(_lastProgressSave).inSeconds >= 5) {
      _lastProgressSave = DateTime.now();
      _saveProgress();
    }
  }

  void _saveProgress() {
    if (_controller == null) return;
    final box = Hive.box('userBox');
    box.put('pos_${widget.videoId}', _controller!.value.position.inSeconds);
  }

  void _seekRelative(int seconds) {
    if (_controller == null || !_isPlayerReady) return;
    final currentPosition = _controller!.value.position;
    final totalDuration = _controller!.metadata.duration;
    var newPosition = currentPosition + Duration(seconds: seconds);

    if (newPosition < Duration.zero) {
      newPosition = Duration.zero;
    } else if (totalDuration > Duration.zero && newPosition > totalDuration) {
      newPosition = totalDuration;
    }

    _controller!.seekTo(newPosition);
  }

  @override
  void dispose() {
    _saveProgress();
    _bridge?.dispose();
    _controller?.dispose();
    _commentController.dispose();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Colors.blueAccent),
        ),
      );
    }

    final bool isFullScreen = _controller!.value.isFullScreen;

    return YoutubePlayerBuilder(
      // Callbacks remove kiye → flicker fix
      player: CoursePlayer(
        controller: _controller!,
        bridge: _bridge!,
        showVideoProgressIndicator: false,
        // progressIndicatorColor: Colors.red,
        progressColors: const ProgressBarColors(
          playedColor: Colors.red,
          handleColor: Colors.redAccent,
        ),
        onReady: () {
          if (mounted) setState(() => _isPlayerReady = true);
        },
      ),
      builder: (context, player) {
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: isFullScreen
              ? null
              : AppBar(
                  elevation: 0,
                  backgroundColor: Colors.white,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
                    onPressed: () => Navigator.pop(context),
                  ),
                  title: Text(
                    "Video Player",
                    style: GoogleFonts.inter(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
          body: Column(
            children: [
              // Video Player Section
              Stack(
                children: [
                  player,
                  // // Double tap seek sirf portrait mode mein
                  // if (!isFullScreen)
                  Positioned.fill(
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onDoubleTap: () => _seekRelative(-10),
                            behavior: HitTestBehavior.translucent,
                          ),
                        ),
                        const Spacer(),
                        Expanded(
                          child: GestureDetector(
                            onDoubleTap: () => _seekRelative(10),
                            behavior: HitTestBehavior.translucent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Comments & Info sirf portrait mode mein
              if (!isFullScreen) ...[
                _buildVideoInfo(),
                const Divider(),
                _buildCommentSection(),
                _buildCommentInput(),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildVideoInfo() {
    return Padding(
      padding: EdgeInsets.all(12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _controller!.metadata.title.isEmpty
                ? ""
                : _controller!.metadata.title,
            style: GoogleFonts.inter(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 5.h),
          Text(
            _controller!.metadata.author,
            style: GoogleFonts.inter(fontSize: 12.sp, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentSection() {
    return Expanded(
      child: _comments.isEmpty
          ? Center(
              child: Text(
                "No comments yet",
                style: GoogleFonts.inter(color: Colors.grey),
              ),
            )
          : ListView.builder(
              itemCount: _comments.length,
              itemBuilder: (context, index) {
                final comment = _comments[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF001E6C),
                    child: Text(
                      comment['username'][0].toUpperCase(),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(
                    comment['username'],
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.sp,
                    ),
                  ),
                  subtitle: Text(
                    comment['comment'],
                    style: GoogleFonts.inter(fontSize: 13.sp),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildCommentInput() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              decoration: InputDecoration(
                hintText: "Add a comment...",
                border: InputBorder.none,
                hintStyle: GoogleFonts.inter(fontSize: 14.sp),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send, color: Color(0xFF001E6C)),
            onPressed: () => _addComment(_commentController.text),
          ),
        ],
      ),
    );
  }

  // Fixed _loadComments with safe casting
  Future<void> _loadComments() async {
    final box = await Hive.openBox('userBox');
    final dynamic rawData = box.get(
      'comments_${widget.videoId}',
      defaultValue: <Map<String, dynamic>>[],
    );

    List<Map<String, dynamic>> loadedComments = [];

    if (rawData is List) {
      loadedComments = rawData.map((item) {
        if (item is Map) {
          return Map<String, dynamic>.from(item);
        }
        return <String, dynamic>{};
      }).toList();
    }

    if (mounted) {
      setState(() {
        _comments = loadedComments;
      });
    }
  }

  void _addComment(String text) async {
    if (text.isEmpty) return;

    final newComment = {
      'username': 'You',
      'comment': text,
      'timestamp': DateTime.now().toIso8601String(),
    };

    final box = await Hive.openBox('userBox');

    setState(() {
      _comments.add(newComment);
      _commentController.clear();
    });

    await box.put('comments_${widget.videoId}', _comments);
  }
}

// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:hive/hive.dart';
// import 'package:youtube_player_flutter/youtube_player_flutter.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:flutter_screenutil/flutter_screenutil.dart';

// class NewVideoPage extends StatefulWidget {
//   final String videoId;

//   const NewVideoPage({super.key, required this.videoId});

//   @override
//   State<NewVideoPage> createState() => _NewVideoPageState();
// }

// class _NewVideoPageState extends State<NewVideoPage> {
//   static const Color _primaryColor = Color(0xFF001E6C);

//   YoutubePlayerController? _controller;
//   bool _isPlayerReady = false;
//   bool _hasError = false;
//   DateTime _lastProgressSave = DateTime.fromMillisecondsSinceEpoch(0);

//   String? _seekFeedbackText;
//   bool _seekFeedbackForward = true;
//   Timer? _seekFeedbackTimer;

//   List<Map<String, dynamic>> _comments = [];
//   final TextEditingController _commentController = TextEditingController();

//   @override
//   void initState() {
//     super.initState();
//     _initializePlayer();
//     _loadComments();
//   }

//   Future<void> _initializePlayer() async {
//     final box = Hive.isBoxOpen('userBox')
//         ? Hive.box('userBox')
//         : await Hive.openBox('userBox');
//     final int savedPosition =
//         box.get('pos_${widget.videoId}', defaultValue: 0) as int;
//     final String cleanVideoId =
//         YoutubePlayer.convertUrlToId(widget.videoId) ?? widget.videoId;

//     _controller = YoutubePlayerController(
//       initialVideoId: cleanVideoId,
//       flags: YoutubePlayerFlags(
//         autoPlay: true,
//         mute: false,
//         startAt: savedPosition,
//         disableDragSeek: false,
//         loop: false,
//         isLive: false,
//         forceHD: false,
//         enableCaption: true,
//         hideControls: false,
//         controlsVisibleAtStart: true,
//       ),
//     )..addListener(_onPlayerStateChange);

//     if (mounted) {
//       setState(() {});
//     }
//   }

//   void _onPlayerStateChange() {
//     if (!mounted || _controller == null) return;

//     final value = _controller!.value;

//     if (value.isReady && !_isPlayerReady) {
//       setState(() {
//         _isPlayerReady = true;
//         _hasError = false;
//       });
//     }

//     if (value.hasError && !_hasError) {
//       setState(() => _hasError = true);
//     } else if (!value.hasError && _hasError) {
//       setState(() => _hasError = false);
//     }

//     if (value.isPlaying) {
//       final now = DateTime.now();
//       if (now.difference(_lastProgressSave).inSeconds >= 5) {
//         _lastProgressSave = now;
//         _saveProgress();
//       }
//     } else if (value.playerState == PlayerState.paused) {
//       _saveProgress();
//     }
//   }

//   void _saveProgress() {
//     if (_controller == null || !Hive.isBoxOpen('userBox')) return;
//     final box = Hive.box('userBox');
//     box.put('pos_${widget.videoId}', _controller!.value.position.inSeconds);
//   }

//   void _seekRelative(int seconds) {
//     if (_controller == null || !_isPlayerReady) return;
//     final currentPosition = _controller!.value.position;
//     final totalDuration = _controller!.metadata.duration;
//     var newPosition = currentPosition + Duration(seconds: seconds);

//     if (newPosition < Duration.zero) {
//       newPosition = Duration.zero;
//     } else if (totalDuration > Duration.zero && newPosition > totalDuration) {
//       newPosition = totalDuration;
//     }

//     _controller!.seekTo(newPosition);
//     _showSeekFeedback(seconds);
//   }

//   void _showSeekFeedback(int seconds) {
//     _seekFeedbackTimer?.cancel();
//     setState(() {
//       _seekFeedbackForward = seconds > 0;
//       _seekFeedbackText = seconds > 0 ? '+${seconds}s' : '${seconds}s';
//     });
//     _seekFeedbackTimer = Timer(const Duration(milliseconds: 650), () {
//       if (mounted) {
//         setState(() => _seekFeedbackText = null);
//       }
//     });
//   }

//   void _retryPlayer() {
//     if (_controller == null) return;
//     final cleanVideoId =
//         YoutubePlayer.convertUrlToId(widget.videoId) ?? widget.videoId;
//     setState(() {
//       _hasError = false;
//       _isPlayerReady = false;
//     });
//     _controller!.load(cleanVideoId);
//   }

//   @override
//   void dispose() {
//     _seekFeedbackTimer?.cancel();
//     _saveProgress();
//     _controller?.removeListener(_onPlayerStateChange);
//     _controller?.dispose();
//     _commentController.dispose();
//     SystemChrome.setPreferredOrientations(DeviceOrientation.values);
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     if (_controller == null) {
//       return const Scaffold(
//         backgroundColor: Colors.white,
//         body: Center(
//           child: CircularProgressIndicator(color: _primaryColor),
//         ),
//       );
//     }

//     final bool isFullScreen = _controller!.value.isFullScreen;

//     return YoutubePlayerBuilder(
//       player: YoutubePlayer(
//         controller: _controller!,
//         showVideoProgressIndicator: true,
//         progressIndicatorColor: _primaryColor,
//         progressColors: const ProgressBarColors(
//           playedColor: Colors.red,
//           handleColor: Colors.redAccent,
//           bufferedColor: Colors.white38,
//         ),
//         onReady: () {
//           if (mounted) {
//             setState(() {
//               _isPlayerReady = true;
//               _hasError = false;
//             });
//           }
//         },
//       ),
//       builder: (context, player) {
//         return Scaffold(
//           backgroundColor: const Color(0xFFF8F9FC),
//           appBar: isFullScreen
//               ? null
//               : AppBar(
//                   elevation: 0,
//                   scrolledUnderElevation: 0,
//                   backgroundColor: Colors.white,
//                   surfaceTintColor: Colors.white,
//                   leading: IconButton(
//                     icon: const Icon(
//                       Icons.arrow_back_ios_new_rounded,
//                       color: Colors.black87,
//                       size: 20,
//                     ),
//                     onPressed: () => Navigator.pop(context),
//                   ),
//                   title: Text(
//                     "Video Player",
//                     style: GoogleFonts.inter(
//                       color: Colors.black87,
//                       fontSize: 17.sp,
//                       fontWeight: FontWeight.w700,
//                     ),
//                   ),
//                   bottom: PreferredSize(
//                     preferredSize: const Size.fromHeight(1),
//                     child: Container(
//                       height: 1,
//                       color: Colors.grey.shade200,
//                     ),
//                   ),
//                 ),
//           body: Column(
//             children: [
//               // Video Player Section
//               Stack(
//                 children: [
//                   player,
//                   Positioned.fill(
//                     child: Row(
//                       children: [
//                         Expanded(
//                           child: GestureDetector(
//                             onDoubleTap: () => _seekRelative(-10),
//                             behavior: HitTestBehavior.translucent,
//                           ),
//                         ),
//                         const Spacer(),
//                         Expanded(
//                           child: GestureDetector(
//                             onDoubleTap: () => _seekRelative(10),
//                             behavior: HitTestBehavior.translucent,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   if (_seekFeedbackText != null)
//                     Positioned.fill(
//                       child: IgnorePointer(
//                         child: Align(
//                           alignment: _seekFeedbackForward
//                               ? const Alignment(0.65, 0)
//                               : const Alignment(-0.65, 0),
//                           child: AnimatedOpacity(
//                             opacity: _seekFeedbackText != null ? 1.0 : 0.0,
//                             duration: const Duration(milliseconds: 180),
//                             child: Container(
//                               padding: EdgeInsets.symmetric(
//                                 horizontal: 14.w,
//                                 vertical: 8.h,
//                               ),
//                               decoration: BoxDecoration(
//                                 color: Colors.black.withValues(alpha: 0.65),
//                                 borderRadius: BorderRadius.circular(24.r),
//                               ),
//                               child: Row(
//                                 mainAxisSize: MainAxisSize.min,
//                                 children: [
//                                   if (!_seekFeedbackForward) ...[
//                                     const Icon(
//                                       Icons.fast_rewind_rounded,
//                                       color: Colors.white,
//                                       size: 20,
//                                     ),
//                                     SizedBox(width: 4.w),
//                                   ],
//                                   Text(
//                                     _seekFeedbackText!,
//                                     style: GoogleFonts.inter(
//                                       color: Colors.white,
//                                       fontWeight: FontWeight.w600,
//                                       fontSize: 13.sp,
//                                     ),
//                                   ),
//                                   if (_seekFeedbackForward) ...[
//                                     SizedBox(width: 4.w),
//                                     const Icon(
//                                       Icons.fast_forward_rounded,
//                                       color: Colors.white,
//                                       size: 20,
//                                     ),
//                                   ],
//                                 ],
//                               ),
//                             ),
//                           ),
//                         ),
//                       ),
//                     ),
//                   if (_hasError)
//                     Positioned.fill(
//                       child: Container(
//                         color: Colors.black.withValues(alpha: 0.78),
//                         child: Center(
//                           child: Column(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               const Icon(
//                                 Icons.error_outline_rounded,
//                                 color: Colors.white70,
//                                 size: 36,
//                               ),
//                               SizedBox(height: 8.h),
//                               Text(
//                                 "Unable to play video",
//                                 style: GoogleFonts.inter(
//                                   color: Colors.white,
//                                   fontSize: 14.sp,
//                                   fontWeight: FontWeight.w600,
//                                 ),
//                               ),
//                               SizedBox(height: 10.h),
//                               ElevatedButton.icon(
//                                 onPressed: _retryPlayer,
//                                 style: ElevatedButton.styleFrom(
//                                   backgroundColor: _primaryColor,
//                                   foregroundColor: Colors.white,
//                                   shape: RoundedRectangleBorder(
//                                     borderRadius: BorderRadius.circular(20.r),
//                                   ),
//                                 ),
//                                 icon: const Icon(Icons.refresh_rounded, size: 18),
//                                 label: Text(
//                                   "Retry",
//                                   style: GoogleFonts.inter(
//                                     fontWeight: FontWeight.w600,
//                                     fontSize: 13.sp,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//                 ],
//               ),

//               // Comments & Info sirf portrait mode mein
//               if (!isFullScreen) ...[
//                 _buildVideoInfo(),
//                 _buildCommentHeader(),
//                 _buildCommentSection(),
//                 _buildCommentInput(),
//               ],
//             ],
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildVideoInfo() {
//     final title = _controller!.metadata.title;
//     final author = _controller!.metadata.author;

//     return Container(
//       width: double.infinity,
//       color: Colors.white,
//       padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             title.isEmpty ? "Loading video details..." : title,
//             style: GoogleFonts.inter(
//               fontSize: 15.sp,
//               fontWeight: FontWeight.w700,
//               color: Colors.black87,
//               height: 1.35,
//             ),
//             maxLines: 2,
//             overflow: TextOverflow.ellipsis,
//           ),
//           if (author.isNotEmpty) ...[
//             SizedBox(height: 6.h),
//             Row(
//               children: [
//                 Icon(
//                   Icons.play_circle_fill_rounded,
//                   size: 16.sp,
//                   color: _primaryColor,
//                 ),
//                 SizedBox(width: 6.w),
//                 Expanded(
//                   child: Text(
//                     author,
//                     style: GoogleFonts.inter(
//                       fontSize: 12.sp,
//                       fontWeight: FontWeight.w500,
//                       color: Colors.grey.shade600,
//                     ),
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   Widget _buildCommentHeader() {
//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         border: Border(
//           top: BorderSide(color: Colors.grey.shade200),
//           bottom: BorderSide(color: Colors.grey.shade200),
//         ),
//       ),
//       child: Row(
//         children: [
//           Text(
//             "Comments",
//             style: GoogleFonts.inter(
//               fontSize: 14.sp,
//               fontWeight: FontWeight.w700,
//               color: Colors.black87,
//             ),
//           ),
//           SizedBox(width: 6.w),
//           Container(
//             padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
//             decoration: BoxDecoration(
//               color: _primaryColor.withValues(alpha: 0.1),
//               borderRadius: BorderRadius.circular(12.r),
//             ),
//             child: Text(
//               "${_comments.length}",
//               style: GoogleFonts.inter(
//                 fontSize: 11.sp,
//                 fontWeight: FontWeight.w700,
//                 color: _primaryColor,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildCommentSection() {
//     return Expanded(
//       child: _comments.isEmpty
//           ? Center(
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Icon(
//                     Icons.chat_bubble_outline_rounded,
//                     size: 36.sp,
//                     color: Colors.grey.shade400,
//                   ),
//                   SizedBox(height: 8.h),
//                   Text(
//                     "No comments yet",
//                     style: GoogleFonts.inter(
//                       color: Colors.grey.shade600,
//                       fontSize: 13.sp,
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                   SizedBox(height: 2.h),
//                   Text(
//                     "Be the first to share your thoughts",
//                     style: GoogleFonts.inter(
//                       color: Colors.grey.shade400,
//                       fontSize: 12.sp,
//                     ),
//                   ),
//                 ],
//               ),
//             )
//           : ListView.separated(
//               padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
//               itemCount: _comments.length,
//               separatorBuilder: (_, __) => SizedBox(height: 8.h),
//               itemBuilder: (context, index) {
//                 final comment = _comments[index];
//                 final username = (comment['username'] ?? 'You').toString();
//                 final initial =
//                     username.isNotEmpty ? username[0].toUpperCase() : 'U';
//                 final text = (comment['comment'] ?? '').toString();

//                 return Container(
//                   padding: EdgeInsets.all(10.w),
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     borderRadius: BorderRadius.circular(12.r),
//                     border: Border.all(color: Colors.grey.shade200),
//                   ),
//                   child: Row(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       CircleAvatar(
//                         radius: 16.r,
//                         backgroundColor: _primaryColor,
//                         child: Text(
//                           initial,
//                           style: GoogleFonts.inter(
//                             color: Colors.white,
//                             fontWeight: FontWeight.w700,
//                             fontSize: 13.sp,
//                           ),
//                         ),
//                       ),
//                       SizedBox(width: 10.w),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               username,
//                               style: GoogleFonts.inter(
//                                 fontWeight: FontWeight.w700,
//                                 fontSize: 12.5.sp,
//                                 color: Colors.black87,
//                               ),
//                             ),
//                             SizedBox(height: 3.h),
//                             Text(
//                               text,
//                               style: GoogleFonts.inter(
//                                 fontSize: 13.sp,
//                                 color: Colors.black87,
//                                 height: 1.35,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                 );
//               },
//             ),
//     );
//   }

//   Widget _buildCommentInput() {
//     return SafeArea(
//       top: false,
//       child: Container(
//         padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           border: Border(top: BorderSide(color: Colors.grey.shade200)),
//         ),
//         child: Row(
//           children: [
//             Expanded(
//               child: Container(
//                 padding: EdgeInsets.symmetric(horizontal: 14.w),
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFF3F5F9),
//                   borderRadius: BorderRadius.circular(24.r),
//                 ),
//                 child: TextField(
//                   controller: _commentController,
//                   textInputAction: TextInputAction.send,
//                   onSubmitted: _addComment,
//                   style: GoogleFonts.inter(fontSize: 13.5.sp),
//                   decoration: InputDecoration(
//                     hintText: "Add a comment...",
//                     border: InputBorder.none,
//                     hintStyle: GoogleFonts.inter(
//                       fontSize: 13.5.sp,
//                       color: Colors.grey.shade500,
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//             SizedBox(width: 8.w),
//             Material(
//               color: _primaryColor,
//               shape: const CircleBorder(),
//               child: InkWell(
//                 customBorder: const CircleBorder(),
//                 onTap: () => _addComment(_commentController.text),
//                 child: Padding(
//                   padding: EdgeInsets.all(10.w),
//                   child: const Icon(
//                     Icons.send_rounded,
//                     color: Colors.white,
//                     size: 18,
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // Fixed _loadComments with safe casting
//   Future<void> _loadComments() async {
//     final box = Hive.isBoxOpen('userBox')
//         ? Hive.box('userBox')
//         : await Hive.openBox('userBox');
//     final dynamic rawData = box.get(
//       'comments_${widget.videoId}',
//       defaultValue: <Map<String, dynamic>>[],
//     );

//     List<Map<String, dynamic>> loadedComments = [];

//     if (rawData is List) {
//       loadedComments = rawData.map((item) {
//         if (item is Map) {
//           return Map<String, dynamic>.from(item);
//         }
//         return <String, dynamic>{};
//       }).toList();
//     }

//     if (mounted) {
//       setState(() {
//         _comments = loadedComments;
//       });
//     }
//   }

//   void _addComment(String text) async {
//     final trimmed = text.trim();
//     if (trimmed.isEmpty) return;

//     final newComment = {
//       'username': 'You',
//       'comment': trimmed,
//       'timestamp': DateTime.now().toIso8601String(),
//     };

//     final box = Hive.isBoxOpen('userBox')
//         ? Hive.box('userBox')
//         : await Hive.openBox('userBox');

//     setState(() {
//       _comments.add(newComment);
//       _commentController.clear();
//     });

//     await box.put('comments_${widget.videoId}', _comments);
//   }
// }
