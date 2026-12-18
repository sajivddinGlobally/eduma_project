import 'dart:async';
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

    if (mounted) {
      setState(() {});
    }
  }

  void _onPlayerStateChange() {
    if (!mounted || _controller == null) return;

    if (_controller!.value.isReady && !_isPlayerReady) {
      setState(() => _isPlayerReady = true);
    }

    if (_controller!.value.isPlaying) {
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
      player: YoutubePlayer(
        controller: _controller!,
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
