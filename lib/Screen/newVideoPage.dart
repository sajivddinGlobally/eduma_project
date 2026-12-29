// import 'dart:async';
// import 'package:eduma_app/Screen/MiniPlayer.dart';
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
//   VideoSession? _session;
//   YoutubePlayerController? get _controller => _session?.controller;
//   bool _minimized = false;
//   bool _isPlayerReady = false;
//   String _videoTitle = '';
//   List<Map<String, dynamic>> _comments = [];
//   final TextEditingController _commentController = TextEditingController();

//   @override
//   void initState() {
//     super.initState();
//     _initializePlayer();
//     _loadComments();
//   }

//   void _initializePlayer() async {
//     // Yahi video mini player me chal rahi hai to wahin se aage chalao.
//     if (MiniPlayer.isPlaying(widget.videoId)) {
//       WidgetsBinding.instance.addPostFrameCallback((_) {
//         if (!mounted) return;
//         final session = MiniPlayer.take();
//         if (session == null) {
//           _startNewVideo();
//         } else {
//           _attach(session);
//         }
//       });
//       return;
//     }
//     MiniPlayer.close();
//     _startNewVideo();
//   }

//   Future<void> _startNewVideo() async {
//     final session = await VideoSession.create(widget.videoId);
//     if (mounted) {
//       _attach(session);
//     } else {
//       session.dispose();
//     }
//   }

//   void _attach(VideoSession session) {
//     session.controller.addListener(_onPlayerStateChange);
//     setState(() {
//       _session = session;
//       _videoTitle = session.controller.metadata.title;
//     });
//   }

//   /// Back aane par video band nahi hoti, mini player me chalti rehti hai.
//   void _onPop(bool didPop) {
//     final session = _session;
//     if (!didPop || session == null || _minimized) return;
//     final value = session.controller.value;
//     if (!value.isReady ||
//         value.hasError ||
//         value.playerState == PlayerState.ended) {
//       return;
//     }
//     session.controller.removeListener(_onPlayerStateChange);
//     setState(() => _minimized = true);
//     MiniPlayer.show(session);
//   }

//   void _onPlayerStateChange() {
//     if (!mounted || _controller == null) return;

//     if (_controller!.value.isReady && !_isPlayerReady) {
//       setState(() => _isPlayerReady = true);
//     }

//     // Title baad me aata hai, isliye aate hi ek baar page refresh.
//     if (_controller!.metadata.title != _videoTitle) {
//       setState(() => _videoTitle = _controller!.metadata.title);
//     }
//   }

//   @override
//   void dispose() {
//     if (!_minimized) {
//       _controller?.removeListener(_onPlayerStateChange);
//       _session?.dispose();
//     }
//     _commentController.dispose();
//     SystemChrome.setPreferredOrientations(DeviceOrientation.values);
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     if (_controller == null) {
//       return const Scaffold(
//         body: Center(
//           child: CircularProgressIndicator(color: Colors.blueAccent),
//         ),
//       );
//     }

//     return PopScope(
//       onPopInvokedWithResult: (didPop, _) => _onPop(didPop),
//       child: _minimized
//           // Page band hone ki animation tak: player mini me ja chuka hai.
//           ? _buildPage(const ColoredBox(color: Colors.black))
//           : YoutubePlayerBuilder(
//               // Callbacks remove kiye → flicker fix
//               player: _session!.buildPlayer(
//                 onReady: () {
//                   if (mounted) setState(() => _isPlayerReady = true);
//                 },
//               ),
//               builder: (context, player) => _buildPage(player),
//             ),
//     );
//   }

//   /// YouTube jaisa ratio: normal video 16:9. 4:3 ya khadi (vertical) video
//   /// apne asli ratio me badi dikhti hai, side me kaali patti nahi aati.
//   Widget _buildPlayerBox(Widget player) {
//     final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
//     return ValueListenableBuilder<double>(
//       valueListenable: _session!.helper.videoRatio,
//       builder: (context, ratio, child) => AspectRatio(
//         aspectRatio: keyboardOpen ? 16 / 9 : ratio.clamp(1.0, 16 / 9),
//         child: child,
//       ),
//       child: player,
//     );
//   }

//   Widget _buildPage(Widget player) {
//     final bool isFullScreen = _controller!.value.isFullScreen;
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: isFullScreen
//           ? null
//           : AppBar(
//               elevation: 0,
//               backgroundColor: Colors.white,
//               leading: IconButton(
//                 icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
//                 onPressed: () => Navigator.pop(context),
//               ),
//               title: Text(
//                 "Video Player",
//                 style: GoogleFonts.inter(
//                   color: Colors.black,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ),
//       body: Column(
//         children: [
//           // Video Player Section
//           _buildPlayerBox(player),

//           // Comments & Info sirf portrait mode mein
//           if (!isFullScreen) ...[
//             _buildVideoInfo(),
//             const Divider(),
//             _buildCommentSection(),
//             _buildCommentInput(),
//           ],
//         ],
//       ),
//     );
//   }

//   Widget _buildVideoInfo() {
//     return Padding(
//       padding: EdgeInsets.all(12.w),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             _controller!.metadata.title.isEmpty
//                 ? ""
//                 : _controller!.metadata.title,
//             style: GoogleFonts.inter(
//               fontSize: 16.sp,
//               fontWeight: FontWeight.bold,
//             ),
//             maxLines: 2,
//             overflow: TextOverflow.ellipsis,
//           ),
//           SizedBox(height: 5.h),
//           Text(
//             _controller!.metadata.author,
//             style: GoogleFonts.inter(fontSize: 12.sp, color: Colors.grey),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildCommentSection() {
//     return Expanded(
//       child: _comments.isEmpty
//           ? Center(
//               child: Text(
//                 "No comments yet",
//                 style: GoogleFonts.inter(color: Colors.grey),
//               ),
//             )
//           : ListView.builder(
//               itemCount: _comments.length,
//               itemBuilder: (context, index) {
//                 final comment = _comments[index];
//                 return ListTile(
//                   leading: CircleAvatar(
//                     backgroundColor: const Color(0xFF001E6C),
//                     child: Text(
//                       comment['username'][0].toUpperCase(),
//                       style: const TextStyle(color: Colors.white),
//                     ),
//                   ),
//                   title: Text(
//                     comment['username'],
//                     style: GoogleFonts.inter(
//                       fontWeight: FontWeight.bold,
//                       fontSize: 13.sp,
//                     ),
//                   ),
//                   subtitle: Text(
//                     comment['comment'],
//                     style: GoogleFonts.inter(fontSize: 13.sp),
//                   ),
//                 );
//               },
//             ),
//     );
//   }

//   Widget _buildCommentInput() {
//     const primaryColor = Color(0xFF001E6C);
//     return Container(
//       padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         border: Border(top: BorderSide(color: Colors.grey.shade200)),
//       ),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.end,
//         children: [
//           Expanded(
//             child: TextField(
//               controller: _commentController,
//               minLines: 1,
//               maxLines: 4,
//               textCapitalization: TextCapitalization.sentences,
//               cursorColor: primaryColor,
//               style: GoogleFonts.inter(fontSize: 14.sp, color: Colors.black87),
//               decoration: InputDecoration(
//                 hintText: "Add a comment...",
//                 hintStyle: GoogleFonts.inter(
//                   fontSize: 14.sp,
//                   color: Colors.grey.shade600,
//                 ),
//                 isDense: true,
//                 filled: true,
//                 fillColor: const Color(0xFFF2F4F8),
//                 contentPadding: EdgeInsets.symmetric(
//                   horizontal: 18.w,
//                   vertical: 14.h,
//                 ),
//                 enabledBorder: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(24.r),
//                   borderSide: BorderSide(color: Colors.grey.shade300),
//                 ),
//                 focusedBorder: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(24.r),
//                   borderSide: const BorderSide(color: primaryColor, width: 1.4),
//                 ),
//               ),
//             ),
//           ),
//           SizedBox(width: 8.w),
//           // Kuch likhne par hi send button on hota hai.
//           ValueListenableBuilder<TextEditingValue>(
//             valueListenable: _commentController,
//             builder: (context, value, _) {
//               final text = value.text.trim();
//               return IconButton.filled(
//                 tooltip: 'Send',
//                 style: IconButton.styleFrom(
//                   backgroundColor: primaryColor,
//                   foregroundColor: Colors.white,
//                   disabledBackgroundColor: Colors.grey.shade300,
//                   disabledForegroundColor: Colors.white,
//                 ),
//                 icon: const Icon(Icons.send_rounded, size: 20),
//                 onPressed: text.isEmpty ? null : () => _addComment(text),
//               );
//             },
//           ),
//         ],
//       ),
//     );
//   }

//   // Fixed _loadComments with safe casting
//   Future<void> _loadComments() async {
//     final box = await Hive.openBox('userBox');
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
//     if (text.isEmpty) return;

//     final newComment = {
//       'username': 'You',
//       'comment': text,
//       'timestamp': DateTime.now().toIso8601String(),
//     };

//     final box = await Hive.openBox('userBox');

//     setState(() {
//       _comments.add(newComment);
//       _commentController.clear();
//     });

//     await box.put('comments_${widget.videoId}', _comments);
//   }
// }

import 'dart:async';
import 'package:eduma_app/Screen/MiniPlayer.dart';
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
  VideoSession? _session;
  YoutubePlayerController? get _controller => _session?.controller;
  bool _minimized = false;
  bool _isPlayerReady = false;
  String _videoTitle = '';
  List<Map<String, dynamic>> _comments = [];
  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializePlayer();
    _loadComments();
  }

  void _initializePlayer() async {
    // Yahi video mini player me chal rahi hai to wahin se aage chalao.
    if (MiniPlayer.isPlaying(widget.videoId)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final session = MiniPlayer.take();
        if (session == null) {
          _startNewVideo();
        } else {
          _attach(session);
        }
      });
      return;
    }
    MiniPlayer.close();
    _startNewVideo();
  }

  Future<void> _startNewVideo() async {
    final session = await VideoSession.create(widget.videoId);
    if (mounted) {
      _attach(session);
    } else {
      session.dispose();
    }
  }

  void _attach(VideoSession session) {
    session.controller.addListener(_onPlayerStateChange);
    setState(() {
      _session = session;
      _videoTitle = session.controller.metadata.title;
    });
  }

  /// Back aane par video band nahi hoti, mini player me chalti rehti hai.
  void _onPop(bool didPop) {
    final session = _session;
    if (!didPop || session == null || _minimized) return;
    final value = session.controller.value;
    if (!value.isReady ||
        value.hasError ||
        value.playerState == PlayerState.ended) {
      return;
    }
    session.controller.removeListener(_onPlayerStateChange);
    setState(() => _minimized = true);
    MiniPlayer.show(session);
  }

  void _onPlayerStateChange() {
    if (!mounted || _controller == null) return;

    if (_controller!.value.isReady && !_isPlayerReady) {
      setState(() => _isPlayerReady = true);
    }

    // Title baad me aata hai, isliye aate hi ek baar page refresh.
    if (_controller!.metadata.title != _videoTitle) {
      setState(() => _videoTitle = _controller!.metadata.title);
    }
  }

  @override
  void dispose() {
    if (!_minimized) {
      _controller?.removeListener(_onPlayerStateChange);
      _session?.dispose();
    }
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

    return PopScope(
      onPopInvokedWithResult: (didPop, _) => _onPop(didPop),
      child: _minimized
          // Page band hone ki animation tak: player mini me ja chuka hai.
          ? _buildPage(const ColoredBox(color: Colors.black))
          : YoutubePlayerBuilder(
              // Callbacks remove kiye → flicker fix
              player: _session!.buildPlayer(
                onReady: () {
                  if (mounted) setState(() => _isPlayerReady = true);
                },
              ),
              builder: (context, player) => _buildPage(player),
            ),
    );
  }

  /// YouTube jaisa ratio: normal video 16:9. 4:3 ya khadi (vertical) video
  /// apne asli ratio me badi dikhti hai, side me kaali patti nahi aati.
  Widget _buildPlayerBox(Widget player) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return ValueListenableBuilder<double>(
      valueListenable: _session!.helper.videoRatio,
      builder: (context, ratio, child) => AspectRatio(
        aspectRatio: keyboardOpen ? 16 / 9 : ratio.clamp(1.0, 16 / 9),
        child: child,
      ),
      child: player,
    );
  }

  Widget _buildPage(Widget player) {
    final bool isFullScreen = _controller!.value.isFullScreen;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Video Player Section
          _buildPlayerBox(player),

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
    const primaryColor = Color(0xFF001E6C);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              minLines: 1,
              maxLines: 4,
              textAlignVertical: TextAlignVertical.center,
              textCapitalization: TextCapitalization.sentences,
              cursorColor: primaryColor,
              style: GoogleFonts.inter(fontSize: 16.sp, color: Colors.black87),
              decoration: InputDecoration(
                hintText: "Add a comment...",
                hintStyle: GoogleFonts.inter(
                  fontSize: 14.sp,
                  color: Colors.grey.shade600,
                ),
                isDense: true,
                // Send button bhi 48 ka hai, isliye dono barabar dikhte hain.
                constraints: const BoxConstraints(minHeight: 40),
                filled: true,
                fillColor: const Color(0xFFF2F4F8),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 18.w,
                  vertical: 14.h,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24.r),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24.r),
                  borderSide: const BorderSide(color: primaryColor, width: 1.4),
                ),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          // Kuch likhne par hi send button on hota hai.
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _commentController,
            builder: (context, value, _) {
              final text = value.text.trim();
              return IconButton.filled(
                tooltip: 'Send',
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(45),
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  disabledForegroundColor: Colors.white,
                ),
                icon: const Icon(Icons.send_rounded, size: 20),
                onPressed: text.isEmpty ? null : () => _addComment(text),
              );
            },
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
