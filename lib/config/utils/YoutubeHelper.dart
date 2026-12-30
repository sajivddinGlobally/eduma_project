// import 'dart:async';
// import 'dart:collection';
// import 'dart:convert';
// import 'dart:developer';

// import 'package:flutter/widgets.dart';
// import 'package:flutter_inappwebview/flutter_inappwebview.dart'
//     show InAppWebViewController, UserScript, UserScriptInjectionTime;
// import 'package:hive/hive.dart';
// import 'package:youtube_player_flutter/youtube_player_flutter.dart';

// /// Caption ke mode:
// /// off     -> captions band
// /// auto    -> video ki apni language ke captions (YouTube auto captions bhi)
// /// hindi   -> Hindi captions, na ho to auto-translate karke Hindi
// /// english -> English captions, na ho to auto-translate karke English
// enum CourseCaptionMode {
//   off('Off', ''),
//   auto('Auto', ''),
//   hindi('Hindi', 'hi'),
//   english('English', 'en');

//   const CourseCaptionMode(this.label, this.languageCode);

//   final String label;
//   final String languageCode;
// }

// /// Video ki awaaz. Hindi / English tabhi chalti hai jab YouTube par us video
// /// me us language ka audio track ho (YouTube auto dubbing ya khud upload kiya).
// enum CourseSound {
//   original('Original', ''),
//   hindi('Hindi', 'hi'),
//   english('English', 'en');

//   const CourseSound(this.label, this.languageCode);

//   final String label;
//   final String languageCode;
// }

// /// YouTube player ke captions, English, quality, zoom aur 10 second seek.
// ///
// /// youtube_player_flutter me caption track, English translation, quality aur
// /// zoom ke method nahi hain. Isliye usi ke webview me chhoti si script daal kar
// /// YouTube player ke apne functions call karte hain. Video wahi official
// /// YouTube player chalata hai, koi alag stream nahi nikalti.
// class YoutubeHelper {
//   YoutubeHelper(this._controller) {
//     captionMode = ValueNotifier(_savedCaptionMode(_captionModeKey));
//     final language = _savedCaptionMode(_captionLanguageKey);
//     captionLanguage = ValueNotifier(
//       captionMode.value != CourseCaptionMode.off
//           ? captionMode.value
//           : language == CourseCaptionMode.off
//           ? CourseCaptionMode.auto
//           : language,
//     );
//     _controller.addListener(_onPlayerChange);
//   }

//   // Video khulne par YouTube jaisa:
//   // Sound   -> hamesha Original
//   // Quality -> hamesha Auto
//   // Caption -> pehli baar Off, uske baad user ki pichhli choice
//   static const String _captionModeKey = 'player_cc_mode';
//   static const String _captionLanguageKey = 'player_cc_language';
//   static const double maxZoom = 4.0;

//   final YoutubePlayerController _controller;

//   late final ValueNotifier<CourseCaptionMode> captionMode;

//   /// Chuni hui caption language. CC off karne par bhi yaad rehti hai.
//   late final ValueNotifier<CourseCaptionMode> captionLanguage;

//   /// Is video me jin languages ke captions pehle se hain (hi, en...).
//   final ValueNotifier<List<String>> captionTracks = ValueNotifier(const []);

//   /// Is video ke liye chuni hui awaaz.
//   final ValueNotifier<CourseSound> sound = ValueNotifier(CourseSound.original);

//   /// Is video me jin languages ki awaaz hai (hi, en...). Khali = abhi pata nahi.
//   final ValueNotifier<List<String>> soundLanguages = ValueNotifier(const []);

//   /// YouTube se awaaz ki jaankari aa gayi ya nahi.
//   final ValueNotifier<bool> soundChecked = ValueNotifier(false);

//   /// Video kis language me hai (hi, en...). Khali = abhi pata nahi.
//   final ValueNotifier<String> videoLanguage = ValueNotifier('');

//   /// Is video me jo quality available hain (YouTube ke naam: hd720, large...).
//   final ValueNotifier<List<String>> qualityLevels = ValueNotifier(const []);

//   /// User ne is video ke liye jo quality chuni hai.
//   final ValueNotifier<String> selectedQuality = ValueNotifier('auto');

//   /// YouTube abhi sach me jo quality chala raha hai.
//   final ValueNotifier<String> playingQuality = ValueNotifier('');

//   /// Video ka asli ratio (width / height). Pata na ho to YouTube wala 16:9.
//   final ValueNotifier<double> videoRatio = ValueNotifier(16 / 9);

//   final ValueNotifier<double> zoomScale = ValueNotifier(1.0);

//   /// Zoom ka pan, player ke size ke hisse me (0.5 = aadhi width/height).
//   Offset zoomOffset = Offset.zero;

//   final ValueNotifier<bool> controlsVisible = ValueNotifier(false);

//   /// Double tap ka indicator: +10, +20 ya -10... (0 = kuch nahi dikhana).
//   final ValueNotifier<int> seekFeedback = ValueNotifier(0);

//   /// Player ke upar thodi der dikhne wala message.
//   final ValueNotifier<String?> message = ValueNotifier(null);

//   InAppWebViewController? _webView;
//   Timer? _messageTimer;
//   Timer? _seekTimer;
//   Duration _seekTarget = Duration.zero;
//   bool _scriptInstalled = false;
//   bool _startSettingsApplied = false;
//   bool _captionAskedByUser = false;
//   bool _soundAskedByUser = false;
//   bool _zoomSending = false;
//   bool _zoomPending = false;
//   bool _disposed = false;

//   void _onPlayerChange() {
//     if (_disposed) return;
//     final value = _controller.value;

//     final webView = value.webViewController;
//     if (webView != null && _webView == null) {
//       _webView = webView;
//       _prepareWebView(webView);
//     }

//     if (value.isReady && !_scriptInstalled) {
//       _scriptInstalled = true;
//       _run(_pageScript);
//     }

//     if (_scriptInstalled && value.isPlaying && !_startSettingsApplied) {
//       _startSettingsApplied = true;
//       refreshState();
//       _sendCaptionMode();
//       // YouTube phone ki language dekhkar khud dubbed awaaz ya purani quality
//       // laga sakta hai, isliye shuru me Original aur Auto pakka karte hain.
//       _command('quality', selectedQuality.value);
//       _command('sound', sound.value.name);
//     }

//     controlsVisible.value = value.isControlsVisible;
//   }

//   Future<void> _prepareWebView(InAppWebViewController webView) async {
//     webView.addJavaScriptHandler(
//       handlerName: 'CoursePlayerState',
//       callback: _onStateFromPlayer,
//     );
//     try {
//       // YouTube iframe load hone se pehle uske andar script lagani hai.
//       await webView.addUserScript(
//         userScript: UserScript(
//           source: _frameScript,
//           injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
//           forMainFrameOnly: false,
//           allowedOriginRules: {
//             'https://www.youtube.com',
//             'https://www.youtube-nocookie.com',
//           },
//         ),
//       );
//     } catch (e) {
//       log('YoutubeHelper script error: $e');
//     }
//   }

//   void _onStateFromPlayer(List<dynamic> args) {
//     if (_disposed || args.isEmpty || args.first is! Map) return;
//     final state = args.first as Map;

//     final levels = state['levels'];
//     if (levels is List && levels.isNotEmpty) {
//       qualityLevels.value = levels.map((e) => e.toString()).toList();
//     }
//     final quality = state['quality'];
//     if (quality is String && quality.isNotEmpty) {
//       playingQuality.value = quality;
//     }
//     final tracks = state['captionTracks'];
//     if (tracks is List && tracks.isNotEmpty) {
//       captionTracks.value = tracks.map((e) => e.toString()).toList();
//     }
//     final languages = state['soundLanguages'];
//     if (languages is List && languages.isNotEmpty) {
//       soundLanguages.value = languages.map((e) => e.toString()).toList();
//     }
//     if (state['soundChecked'] == true) soundChecked.value = true;
//     final language = state['videoLanguage'];
//     if (language is String && language.isNotEmpty) {
//       videoLanguage.value = language;
//     }
//     if (state['soundResult'] == 'none' &&
//         state['sound'] == sound.value.name &&
//         sound.value != CourseSound.original) {
//       // Is video me ye awaaz nahi hai, original chalti rahegi.
//       if (_soundAskedByUser) {
//         showMessage('${sound.value.label} sound not available');
//       }
//       sound.value = CourseSound.original;
//     }
//     final ratio = state['ratio'];
//     if (ratio is num && ratio > 0) {
//       // 426x240 jaise size me ratio thoda idhar udhar hota hai, use 16:9 hi mano.
//       final isWide = (ratio - 16 / 9).abs() < 0.05;
//       videoRatio.value = isWide ? 16 / 9 : ratio.toDouble();
//     }
//     if (state['captionResult'] == 'none' && _captionAskedByUser) {
//       _captionAskedByUser = false;
//       showMessage('No captions available');
//     }
//   }

//   // ---------------- Captions + English translation ----------------

//   /// CC button: captions on/off. On karne par pichhli chuni hui language aati hai.
//   void toggleCaptions() {
//     setCaptionMode(
//       captionMode.value == CourseCaptionMode.off
//           ? captionLanguage.value
//           : CourseCaptionMode.off,
//     );
//   }

//   /// Language list se: Off, Auto, Hindi ya English.
//   void setCaptionMode(CourseCaptionMode mode) {
//     captionMode.value = mode;
//     if (mode != CourseCaptionMode.off) captionLanguage.value = mode;
//     _captionAskedByUser = mode != CourseCaptionMode.off;
//     if (Hive.isBoxOpen('userBox')) {
//       Hive.box('userBox')
//         ..put(_captionModeKey, mode.name)
//         ..put(_captionLanguageKey, captionLanguage.value.name);
//     }
//     showMessage(
//       mode == CourseCaptionMode.off
//           ? 'Captions off'
//           : 'Captions: ${captionLabel(mode)}',
//     );
//     _sendCaptionMode();
//   }

//   /// Hindi video me "Auto" aur "Hindi" ek hi cheez hain (English me bhi aise
//   /// hi), isliye YouTube jaisi ek hi line dikhate hain.
//   bool _isVideoLanguage(String code) =>
//       code.isNotEmpty && code == videoLanguage.value;

//   List<CourseCaptionMode> get captionOptions => CourseCaptionMode.values
//       .where((mode) => !_isVideoLanguage(mode.languageCode))
//       .toList();

//   bool isCaptionSelected(CourseCaptionMode mode) =>
//       mode == captionMode.value ||
//       (mode == CourseCaptionMode.auto &&
//           _isVideoLanguage(captionMode.value.languageCode));

//   /// Auto ki jagah video ki language ka naam, jaise "Hindi".
//   String captionLabel(CourseCaptionMode mode) {
//     if (mode != CourseCaptionMode.auto) return mode.label;
//     return CourseCaptionMode.values
//         .firstWhere(
//           (other) => _isVideoLanguage(other.languageCode),
//           orElse: () => mode,
//         )
//         .label;
//   }

//   List<CourseSound> get soundOptions => CourseSound.values
//       .where((value) => !_isVideoLanguage(value.languageCode))
//       .toList();

//   bool isSoundSelected(CourseSound value) =>
//       value == sound.value ||
//       (value == CourseSound.original &&
//           _isVideoLanguage(sound.value.languageCode));

//   /// Original ke saath video ki language, jaise "Hindi (original)".
//   String soundLabel(CourseSound value) {
//     if (value != CourseSound.original) return value.label;
//     for (final other in CourseSound.values) {
//       if (_isVideoLanguage(other.languageCode)) {
//         return '${other.label} (original)';
//       }
//     }
//     return value.label;
//   }

//   /// Is language ke captions video me nahi hain, YouTube translate karega.
//   bool isAutoTranslated(CourseCaptionMode mode) =>
//       mode.languageCode.isNotEmpty &&
//       captionTracks.value.isNotEmpty &&
//       !captionTracks.value.any((code) => code.startsWith(mode.languageCode));

//   void _sendCaptionMode() => _command('caption', captionMode.value.name);

//   /// Video khulte hi captions dikhane hain ya nahi.
//   static bool get captionsOnAtStart =>
//       _savedCaptionMode(_captionModeKey) != CourseCaptionMode.off;

//   static CourseCaptionMode _savedCaptionMode(String key) {
//     if (!Hive.isBoxOpen('userBox')) return CourseCaptionMode.off;
//     final saved = Hive.box('userBox').get(key);
//     return CourseCaptionMode.values.firstWhere(
//       (mode) => mode.name == saved,
//       orElse: () => CourseCaptionMode.off,
//     );
//   }

//   // ---------------- Quality ----------------

//   void setQuality(String quality) {
//     selectedQuality.value = quality;
//     _command('quality', quality);
//   }

//   void refreshState() => _command('state', '');

//   // ---------------- Sound (audio track) ----------------

//   void setSound(CourseSound value) {
//     sound.value = value;
//     _soundAskedByUser = true;
//     showMessage('Sound: ${soundLabel(value)}');
//     _command('sound', value.name);
//   }

//   bool isSoundAvailable(CourseSound value) =>
//       value == CourseSound.original ||
//       soundLanguages.value.contains(value.languageCode);

//   // ---------------- Double tap seek ----------------

//   /// YouTube jaisa: baar baar double tap karne par 10, 20, 30... judta hai.
//   void seekRelative(int seconds) {
//     final value = _controller.value;
//     if (_disposed || !value.isReady) return;

//     final continuing = _seekTimer?.isActive ?? false;
//     final duration = value.metaData.duration;
//     var target =
//         (continuing ? _seekTarget : value.position) +
//         Duration(seconds: seconds);
//     if (target < Duration.zero) target = Duration.zero;
//     if (duration > Duration.zero && target > duration) target = duration;
//     _seekTarget = target;
//     _controller.seekTo(target);

//     final sameSide = continuing && seekFeedback.value.sign == seconds.sign;
//     seekFeedback.value = sameSide ? seekFeedback.value + seconds : seconds;
//     _seekTimer?.cancel();
//     _seekTimer = Timer(const Duration(milliseconds: 800), () {
//       seekFeedback.value = 0;
//     });
//   }

//   // ---------------- Zoom ----------------

//   void setZoom(double scale, Offset offset) {
//     if (_disposed || !_scriptInstalled) return;
//     final newScale = scale.clamp(1.0, maxZoom).toDouble();
//     // Video ke bahar ka kaala hissa na dikhe, isliye pan ki limit.
//     final limit = (newScale - 1) / 2;
//     zoomOffset = Offset(
//       offset.dx.clamp(-limit, limit).toDouble(),
//       offset.dy.clamp(-limit, limit).toDouble(),
//     );
//     zoomScale.value = newScale;
//     _sendZoom();
//   }

//   /// Zoom button: 1x -> 1.5x -> 2x -> 3x -> 1x
//   void nextZoomStep() {
//     const steps = [1.5, 2.0, 3.0];
//     final current = zoomScale.value;
//     final next = steps.firstWhere(
//       (step) => step > current + 0.05,
//       orElse: () => 1.0,
//     );
//     setZoom(next, zoomOffset * (next / current));
//     showZoomMessage();
//   }

//   void showZoomMessage() =>
//       showMessage('Zoom ${zoomScale.value.toStringAsFixed(1)}x');

//   /// Ek time par ek hi call jati hai, beech wali positions skip hoti hain.
//   /// Isse ungli tez chalane par bhi video nahi atakta.
//   Future<void> _sendZoom() async {
//     if (_zoomSending) {
//       _zoomPending = true;
//       return;
//     }
//     _zoomSending = true;
//     do {
//       _zoomPending = false;
//       final x = (zoomOffset.dx * 100).toStringAsFixed(3);
//       final y = (zoomOffset.dy * 100).toStringAsFixed(3);
//       final scale = zoomScale.value.toStringAsFixed(4);
//       await _run(
//         'window.coursePlayer && window.coursePlayer.zoom($scale, $x, $y);',
//       );
//     } while (_zoomPending && !_disposed);
//     _zoomSending = false;
//   }

//   // ---------------- Common ----------------

//   void showMessage(String text) {
//     if (_disposed) return;
//     _messageTimer?.cancel();
//     message.value = text;
//     _messageTimer = Timer(const Duration(milliseconds: 1800), () {
//       message.value = null;
//     });
//   }

//   void _command(String action, String value) {
//     final command = jsonEncode({'action': action, 'value': value});
//     _run('window.coursePlayer && window.coursePlayer.command($command);');
//   }

//   Future<void> _run(String source) async {
//     if (_disposed || !_scriptInstalled) return;
//     try {
//       await _webView?.evaluateJavascript(source: source);
//     } catch (e) {
//       log('YoutubeHelper js error: $e');
//     }
//   }

//   void dispose() {
//     _disposed = true;
//     _controller.removeListener(_onPlayerChange);
//     _messageTimer?.cancel();
//     _seekTimer?.cancel();
//     seekFeedback.dispose();
//     captionMode.dispose();
//     captionLanguage.dispose();
//     captionTracks.dispose();
//     sound.dispose();
//     soundLanguages.dispose();
//     soundChecked.dispose();
//     videoLanguage.dispose();
//     qualityLevels.dispose();
//     selectedQuality.dispose();
//     playingQuality.dispose();
//     videoRatio.dispose();
//     zoomScale.dispose();
//     controlsVisible.dispose();
//     message.dispose();
//   }

//   // ---------------- JavaScript ----------------

//   /// Captions aur quality ka asli kaam. Yahi code iframe ke andar chalta hai,
//   /// aur agar wahan na chal paye (purana WebView) to bahar wale page me.
//   static const String _coreScript = r'''
//   function createCourseCore(getPlayer, send) {
//     var timer = null, captionResult = '', captionTracks = [];
//     var spokenLanguage = '', sound = 'original', soundResult = '', soundTimer = null, firstTrack = null;
//     var LANGUAGES = {
//       hindi: { languageCode: 'hi', languageName: 'Hindi' },
//       english: { languageCode: 'en', languageName: 'English' }
//     };

//     function call(name) {
//       try {
//         var p = getPlayer();
//         if (!p || typeof p[name] !== 'function') return undefined;
//         return p[name].apply(p, Array.prototype.slice.call(arguments, 1));
//       } catch (e) { return undefined; }
//     }

//     function sendState() {
//       var video = document.querySelector('video');
//       send({
//         ratio: video && video.videoHeight ? video.videoWidth / video.videoHeight : 0,
//         levels: call('getAvailableQualityLevels') || [],
//         quality: call('getPlaybackQuality') || '',
//         captionTracks: captionTracks,
//         soundLanguages: soundLanguages(),
//         soundChecked: isPlayerLoaded(),
//         videoLanguage: videoLanguage(),
//         sound: sound,
//         soundResult: soundResult,
//         captionResult: captionResult
//       });
//     }

//     // Video load hone ke baad hi awaaz ki jaankari pakki hoti hai.
//     function isPlayerLoaded() {
//       var quality = call('getPlaybackQuality');
//       return !!quality && quality !== 'unknown';
//     }

//     // Captions off hon tab bhi video ki boli gayi language pata chale.
//     function readSpokenLanguage() {
//       if (spokenLanguage) return;
//       try {
//         var list = call('getPlayerResponse').captions.playerCaptionsTracklistRenderer.captionTracks;
//         var asr = list.filter(function (t) { return t.kind === 'asr'; })[0];
//         if (asr) spokenLanguage = shortCode(asr.languageCode);
//       } catch (e) {}
//     }

//     function shortCode(code) { return (code || '').toLowerCase().split('-')[0]; }

//     // Har audio track me "hi.4" jaisi id hoti hai: language + type (4 = original).
//     function trackInfo(track) {
//       var id = '';
//       (function scan(value, depth) {
//         if (!value || depth > 3) return;
//         Object.keys(value).forEach(function (key) {
//           if (id) return;
//           var v;
//           try { v = value[key]; } catch (e) { return; }
//           if (typeof v === 'string' && /^[a-z]{2,3}(-[a-z0-9]+)*\.\d+/i.test(v)) id = v;
//           else if (v && typeof v === 'object') scan(v, depth + 1);
//         });
//       })(track, 0);
//       var parts = id.split('.');
//       return { track: track, language: shortCode(parts[0]), type: parseInt(parts[1], 10) || 0 };
//     }

//     function audioTracks() {
//       var list = call('getAvailableAudioTracks');
//       if (!Array.isArray(list)) return [];
//       if (!firstTrack) firstTrack = call('getAudioTrack') || null;
//       return list.map(trackInfo);
//     }

//     function soundLanguages() {
//       readSpokenLanguage();
//       var codes = audioTracks().map(function (t) { return t.language; }).concat(spokenLanguage);
//       return codes.filter(function (code, i) { return code && codes.indexOf(code) === i; });
//     }

//     function videoLanguage() {
//       readSpokenLanguage();
//       var original = audioTracks().filter(function (t) { return t.type === 4; })[0];
//       return (original && original.language) || spokenLanguage;
//     }

//     function setSound(value) {
//       clearTimeout(soundTimer);
//       var previous = sound;
//       sound = value;
//       soundResult = '';
//       var language = LANGUAGES[value], tries = 0;
//       (function attempt() {
//         var tracks = audioTracks();
//         var original = tracks.filter(function (t) { return t.type === 4; })[0];
//         var target;
//         if (!language) {
//           target = original ? original.track : firstTrack;
//           if (previous === 'original' && !target) return;
//         } else {
//           // 2 = descriptive audio, use nahi lena.
//           var matches = tracks.filter(function (t) { return t.language === language.languageCode && t.type !== 2; });
//           var best = matches.filter(function (t) { return t.type === 4; })[0] || matches[0];
//           target = best && best.track;
//         }
//         if (target) {
//           var current = trackInfo(call('getAudioTrack')), wanted = trackInfo(target);
//           var same = target === current.track ||
//             (wanted.language && wanted.language === current.language && wanted.type === current.type);
//           if (!same) call('setAudioTrack', target);
//           soundResult = 'ok';
//           setTimeout(sendState, 1000);
//           return;
//         }
//         // Video pehle se isi language me hai to original hi sahi hai.
//         if (language && spokenLanguage === language.languageCode) { soundResult = 'ok'; sendState(); return; }
//         if (++tries >= 12) { soundResult = language ? 'none' : ''; sendState(); return; }
//         soundTimer = setTimeout(attempt, 500);
//       })();
//     }

//     function pickTrack(mode) {
//       var list = call('getOption', 'captions', 'tracklist', { includeAsr: true });
//       if (!Array.isArray(list) || !list.length) return null;
//       captionTracks = list.map(function (t) { return t.languageCode || ''; });

//       function find(test) { return list.filter(test)[0]; }
//       function isAsr(t) { return t.kind === 'asr'; }

//       // asr track ki language = video me boli gayi language
//       var asr = find(isAsr);
//       if (asr) spokenLanguage = shortCode(asr.languageCode);
//       var spoken = asr
//         ? find(function (t) { return !isAsr(t) && t.languageCode === asr.languageCode; }) || asr
//         : list[0];
//       var language = LANGUAGES[mode];
//       if (!language) return spoken;

//       // Pehle us language ke asli captions, na ho to YouTube se translate.
//       function isWanted(t) { return (t.languageCode || '').toLowerCase().indexOf(language.languageCode) === 0; }
//       var ready = find(function (t) { return isWanted(t) && !isAsr(t); }) || find(isWanted);
//       return ready || Object.assign({}, spoken, { translationLanguage: language });
//     }

//     function setCaption(mode) {
//       clearTimeout(timer);
//       captionResult = '';
//       if (mode === 'off') {
//         var turnOff = function () {
//           call('setOption', 'captions', 'track', {});
//           call('unloadModule', 'captions');
//         };
//         turnOff();
//         // Video shuru hote waqt YouTube captions dobara laga sakta hai.
//         timer = setTimeout(turnOff, 1500);
//         return;
//       }
//       call('loadModule', 'captions');
//       var tries = 0;
//       (function attempt() {
//         var track = pickTrack(mode);
//         if (track) {
//           call('setOption', 'captions', 'track', track);
//           captionResult = 'ok';
//           sendState();
//           // Module load hote hi YouTube apna default laga sakta hai, ek baar phir set.
//           timer = setTimeout(function () { call('setOption', 'captions', 'track', track); }, 1500);
//           return;
//         }
//         if (++tries >= 16) {
//           captionResult = 'none';
//           sendState();
//           return;
//         }
//         timer = setTimeout(attempt, 500);
//       })();
//     }

//     var ORDER = ['highres', 'hd2880', 'hd2160', 'hd1440', 'hd1080', 'hd720', 'large', 'medium', 'small', 'tiny'];
//     var qualityTimer = null;

//     // Chuni hui quality is video me na ho to usse neeche wali sabse achhi lagti hai.
//     function bestMatch(quality, levels) {
//       var available = ORDER.filter(function (q) { return levels.indexOf(q) >= 0; });
//       var lower = available.filter(function (q) { return ORDER.indexOf(q) >= ORDER.indexOf(quality); });
//       return lower[0] || available[available.length - 1];
//     }

//     function setQuality(quality) {
//       clearTimeout(qualityTimer);
//       var tries = 0;
//       (function attempt() {
//         var target = quality === 'auto' ? 'auto' : bestMatch(quality, call('getAvailableQualityLevels') || []);
//         if (!target && ++tries < 20) { qualityTimer = setTimeout(attempt, 500); return; }
//         if (!target) return;
//         call('setPlaybackQualityRange', target, target);
//         call('setPlaybackQuality', target);
//         setTimeout(sendState, 1000);
//         setTimeout(sendState, 4000);
//       })();
//     }

//     return function (command) {
//       if (command.action === 'caption') setCaption(command.value);
//       else if (command.action === 'quality') setQuality(command.value);
//       else if (command.action === 'sound') setSound(command.value);
//       else sendState();
//     };
//   }
// ''';

//   /// YouTube iframe ke andar chalne wali script.
//   static const String _frameScript =
//       '''
// (function () {
//   if (window.__courseBridge || location.pathname.indexOf('/embed/') !== 0) return;
//   window.__courseBridge = true;
//   $_coreScript
//   var run = createCourseCore(
//     function () {
//       return document.getElementById('movie_player') || document.querySelector('.html5-video-player');
//     },
//     function (state) { window.parent.postMessage('course:state:' + JSON.stringify(state), '*'); }
//   );
//   // Video ka size pata chalte hi ya badalte hi Flutter ko batao.
//   ['loadedmetadata', 'resize'].forEach(function (name) {
//     document.addEventListener(name, function () { run({ action: 'state' }); }, true);
//   });
//   window.addEventListener('message', function (e) {
//     if (e.source !== window.parent || typeof e.data !== 'string') return;
//     if (e.data.indexOf('course:command:') !== 0) return;
//     window.parent.postMessage('course:ack', '*');
//     run(JSON.parse(e.data.slice(15)));
//   });
// })();
// ''';

//   /// youtube_player_flutter ke apne page me chalne wali script.
//   static const String _pageScript =
//       '''
// (function () {
//   if (window.coursePlayer) return;
//   $_coreScript
//   var frameReady = false;
//   function frame() { return document.getElementById('player'); }
//   function toFlutter(state) { window.flutter_inappwebview.callHandler('CoursePlayerState', state); }
//   var runHere = createCourseCore(function () { return window.player; }, toFlutter);

//   window.addEventListener('message', function (e) {
//     var f = frame();
//     if (!f || e.source !== f.contentWindow || typeof e.data !== 'string') return;
//     if (e.data === 'course:ack') frameReady = true;
//     else if (e.data.indexOf('course:state:') === 0) toFlutter(JSON.parse(e.data.slice(13)));
//   });

//   var view = { scale: 1, x: 0, y: 0 }, hd = false;

//   // YouTube player ke size ke hisaab se bhi quality chunta hai. User HD chune to
//   // player ko andar se 1080p ke size ka banate hain aur screen par fit karte hain.
//   function renderRatio() {
//     if (!hd) return 1;
//     return Math.min(3, Math.max(1, 1080 / (window.innerHeight * (window.devicePixelRatio || 1))));
//   }

//   function layout() {
//     var f = frame(), w = window.innerWidth, h = window.innerHeight;
//     if (!f || !w || !h) return;
//     var ratio = renderRatio(), plain = ratio === 1 && view.scale === 1;
//     var width = ratio === 1 ? '' : w * ratio + 'px', height = ratio === 1 ? '' : h * ratio + 'px';
//     if (f.style.width !== width) f.style.width = width;
//     if (f.style.height !== height) f.style.height = height;
//     var left = (w - w * view.scale) / 2 + view.x / 100 * w;
//     var top = (h - h * view.scale) / 2 + view.y / 100 * h;
//     f.style.transformOrigin = '0 0';
//     f.style.willChange = plain ? '' : 'transform';
//     f.style.transform = plain ? '' : 'translate(' + left + 'px,' + top + 'px) scale(' + view.scale / ratio + ')';
//   }
//   window.addEventListener('resize', layout);

//   window.coursePlayer = {
//     command: function (command) {
//       var f = frame();
//       if (command.action === 'quality') { hd = /^h/.test(command.value); layout(); }
//       if (f && f.contentWindow) f.contentWindow.postMessage('course:command:' + JSON.stringify(command), '*');
//       if (!frameReady) setTimeout(function () { if (!frameReady) runHere(command); }, 700);
//     },
//     zoom: function (scale, x, y) {
//       view = { scale: scale, x: x, y: y };
//       layout();
//     }
//   };
// })();
// ''';

//   /// YouTube ke quality naam -> user ko dikhne wala label.
//   static final Map<String, String> qualityLabels = UnmodifiableMapView({
//     'auto': 'Auto',
//     'highres': '4320p (8K)',
//     'hd2880': '2880p (5K)',
//     'hd2160': '2160p (4K)',
//     'hd1440': '1440p HD',
//     'hd1080': '1080p HD',
//     'hd720': '720p HD',
//     'large': '480p',
//     'medium': '360p',
//     'small': '240p',
//     'tiny': '144p',
//   });
// }

import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:developer';

import 'package:flutter/widgets.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart'
    show InAppWebViewController, UserScript, UserScriptInjectionTime;
import 'package:hive/hive.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

/// Caption ke mode:
/// off     -> captions band
/// auto    -> video ki apni language ke captions (YouTube auto captions bhi)
/// hindi   -> Hindi captions, na ho to auto-translate karke Hindi
/// english -> English captions, na ho to auto-translate karke English
enum CourseCaptionMode {
  off('Off', ''),
  auto('Auto', ''),
  hindi('Hindi', 'hi'),
  english('English', 'en');

  const CourseCaptionMode(this.label, this.languageCode);

  final String label;
  final String languageCode;
}

/// Video ki awaaz. Hindi / English tabhi chalti hai jab YouTube par us video
/// me us language ka audio track ho (YouTube auto dubbing ya khud upload kiya).
enum CourseSound {
  original('Original', ''),
  hindi('Hindi', 'hi'),
  english('English', 'en');

  const CourseSound(this.label, this.languageCode);

  final String label;
  final String languageCode;
}

/// YouTube player ke captions, English, quality, zoom aur 10 second seek.
///
/// youtube_player_flutter me caption track, English translation, quality aur
/// zoom ke method nahi hain. Isliye usi ke webview me chhoti si script daal kar
/// YouTube player ke apne functions call karte hain. Video wahi official
/// YouTube player chalata hai, koi alag stream nahi nikalti.
class YoutubeHelper {
  YoutubeHelper(this._controller) {
    captionMode = ValueNotifier(_savedCaptionMode(_captionModeKey));
    final language = _savedCaptionMode(_captionLanguageKey);
    captionLanguage = ValueNotifier(
      captionMode.value != CourseCaptionMode.off
          ? captionMode.value
          : language == CourseCaptionMode.off
          ? CourseCaptionMode.auto
          : language,
    );
    _controller.addListener(_onPlayerChange);
  }

  // Video khulne par YouTube jaisa:
  // Sound   -> hamesha Original
  // Quality -> hamesha Auto
  // Caption -> pehli baar Off, uske baad user ki pichhli choice
  static const String _captionModeKey = 'player_cc_mode';
  static const String _captionLanguageKey = 'player_cc_language';
  static const double maxZoom = 4.0;

  final YoutubePlayerController _controller;

  late final ValueNotifier<CourseCaptionMode> captionMode;

  /// Chuni hui caption language. CC off karne par bhi yaad rehti hai.
  late final ValueNotifier<CourseCaptionMode> captionLanguage;

  /// Is video me jin languages ke captions pehle se hain (hi, en...).
  final ValueNotifier<List<String>> captionTracks = ValueNotifier(const []);

  /// Is video ke liye chuni hui awaaz.
  final ValueNotifier<CourseSound> sound = ValueNotifier(CourseSound.original);

  /// Is video me jin languages ki awaaz hai (hi, en...). Khali = abhi pata nahi.
  final ValueNotifier<List<String>> soundLanguages = ValueNotifier(const []);

  /// YouTube se awaaz ki jaankari aa gayi ya nahi.
  final ValueNotifier<bool> soundChecked = ValueNotifier(false);

  /// Video kis language me hai (hi, en...). Khali = abhi pata nahi.
  final ValueNotifier<String> videoLanguage = ValueNotifier('');

  /// Is video me jo quality available hain (YouTube ke naam: hd720, large...).
  final ValueNotifier<List<String>> qualityLevels = ValueNotifier(const []);

  /// User ne is video ke liye jo quality chuni hai.
  final ValueNotifier<String> selectedQuality = ValueNotifier('auto');

  /// YouTube abhi sach me jo quality chala raha hai.
  final ValueNotifier<String> playingQuality = ValueNotifier('');

  /// Video ka asli ratio (width / height). Pata na ho to YouTube wala 16:9.
  final ValueNotifier<double> videoRatio = ValueNotifier(16 / 9);

  final ValueNotifier<double> zoomScale = ValueNotifier(1.0);

  /// Zoom ka pan, player ke size ke hisse me (0.5 = aadhi width/height).
  Offset zoomOffset = Offset.zero;

  final ValueNotifier<bool> controlsVisible = ValueNotifier(false);

  /// Double tap ka indicator: +10, +20 ya -10... (0 = kuch nahi dikhana).
  final ValueNotifier<int> seekFeedback = ValueNotifier(0);

  /// Player ke upar thodi der dikhne wala message.
  final ValueNotifier<String?> message = ValueNotifier(null);

  InAppWebViewController? _webView;
  Timer? _messageTimer;
  Timer? _seekTimer;
  Duration _seekTarget = Duration.zero;
  bool _scriptInstalled = false;
  bool _startSettingsApplied = false;
  bool _captionAskedByUser = false;
  bool _soundAskedByUser = false;
  bool _zoomSending = false;
  bool _zoomPending = false;
  bool _disposed = false;

  void _onPlayerChange() {
    if (_disposed) return;
    final value = _controller.value;

    final webView = value.webViewController;
    if (webView != null && _webView == null) {
      _webView = webView;
      _prepareWebView(webView);
    }

    if (value.isReady && !_scriptInstalled) {
      _scriptInstalled = true;
      _run(_pageScript);
    }

    if (_scriptInstalled && value.isPlaying && !_startSettingsApplied) {
      _startSettingsApplied = true;
      refreshState();
      _sendCaptionMode();
      // YouTube phone ki language dekhkar khud dubbed awaaz ya purani quality
      // laga sakta hai, isliye shuru me Original aur Auto pakka karte hain.
      _command('quality', selectedQuality.value);
      _command('sound', sound.value.name);
    }

    controlsVisible.value = value.isControlsVisible;
  }

  Future<void> _prepareWebView(InAppWebViewController webView) async {
    webView.addJavaScriptHandler(
      handlerName: 'CoursePlayerState',
      callback: _onStateFromPlayer,
    );
    try {
      // YouTube iframe load hone se pehle uske andar script lagani hai.
      await webView.addUserScript(
        userScript: UserScript(
          source: _frameScript,
          injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
          forMainFrameOnly: false,
          allowedOriginRules: {
            'https://www.youtube.com',
            'https://www.youtube-nocookie.com',
          },
        ),
      );
    } catch (e) {
      log('YoutubeHelper script error: $e');
    }
  }

  void _onStateFromPlayer(List<dynamic> args) {
    if (_disposed || args.isEmpty || args.first is! Map) return;
    final state = args.first as Map;

    final levels = state['levels'];
    if (levels is List && levels.isNotEmpty) {
      qualityLevels.value = levels.map((e) => e.toString()).toList();
    }
    final quality = state['quality'];
    if (quality is String && quality.isNotEmpty) {
      playingQuality.value = quality;
    }
    final tracks = state['captionTracks'];
    if (tracks is List && tracks.isNotEmpty) {
      captionTracks.value = tracks.map((e) => e.toString()).toList();
    }
    final languages = state['soundLanguages'];
    if (languages is List && languages.isNotEmpty) {
      soundLanguages.value = languages.map((e) => e.toString()).toList();
    }
    if (state['soundChecked'] == true) soundChecked.value = true;
    final language = state['videoLanguage'];
    if (language is String && language.isNotEmpty) {
      videoLanguage.value = language;
    }
    if (state['soundResult'] == 'none' &&
        state['sound'] == sound.value.name &&
        sound.value != CourseSound.original) {
      // Is video me ye awaaz nahi hai, original chalti rahegi.
      if (_soundAskedByUser) {
        showMessage('${sound.value.label} sound not available');
      }
      sound.value = CourseSound.original;
    }
    final ratio = state['ratio'];
    if (ratio is num && ratio > 0) {
      // 426x240 jaise size me ratio thoda idhar udhar hota hai, use 16:9 hi mano.
      final isWide = (ratio - 16 / 9).abs() < 0.05;
      videoRatio.value = isWide ? 16 / 9 : ratio.toDouble();
    }
    if (state['captionResult'] == 'none' && _captionAskedByUser) {
      _captionAskedByUser = false;
      showMessage('No captions available');
    }
  }

  // ---------------- Captions + English translation ----------------

  /// CC button: captions on/off. On karne par pichhli chuni hui language aati hai.
  void toggleCaptions() {
    setCaptionMode(
      captionMode.value == CourseCaptionMode.off
          ? captionLanguage.value
          : CourseCaptionMode.off,
    );
  }

  /// Language list se: Off, Auto, Hindi ya English.
  void setCaptionMode(CourseCaptionMode mode) {
    captionMode.value = mode;
    if (mode != CourseCaptionMode.off) captionLanguage.value = mode;
    _captionAskedByUser = mode != CourseCaptionMode.off;
    if (Hive.isBoxOpen('userBox')) {
      Hive.box('userBox')
        ..put(_captionModeKey, mode.name)
        ..put(_captionLanguageKey, captionLanguage.value.name);
    }
    showMessage(
      mode == CourseCaptionMode.off
          ? 'Captions off'
          : 'Captions: ${captionLabel(mode)}',
    );
    _sendCaptionMode();
  }

  /// Hindi video me "Auto" aur "Hindi" ek hi cheez hain (English me bhi aise
  /// hi), isliye YouTube jaisi ek hi line dikhate hain.
  bool _isVideoLanguage(String code) =>
      code.isNotEmpty && code == videoLanguage.value;

  List<CourseCaptionMode> get captionOptions => CourseCaptionMode.values
      .where((mode) => !_isVideoLanguage(mode.languageCode))
      .toList();

  bool isCaptionSelected(CourseCaptionMode mode) =>
      mode == captionMode.value ||
      (mode == CourseCaptionMode.auto &&
          _isVideoLanguage(captionMode.value.languageCode));

  /// Auto ki jagah video ki language ka naam, jaise "Hindi".
  String captionLabel(CourseCaptionMode mode) {
    if (mode != CourseCaptionMode.auto) return mode.label;
    return CourseCaptionMode.values
        .firstWhere(
          (other) => _isVideoLanguage(other.languageCode),
          orElse: () => mode,
        )
        .label;
  }

  List<CourseSound> get soundOptions => CourseSound.values
      .where((value) => !_isVideoLanguage(value.languageCode))
      .toList();

  bool isSoundSelected(CourseSound value) =>
      value == sound.value ||
      (value == CourseSound.original &&
          _isVideoLanguage(sound.value.languageCode));

  /// Original ke saath video ki language, jaise "Hindi (original)".
  String soundLabel(CourseSound value) {
    if (value != CourseSound.original) return value.label;
    for (final other in CourseSound.values) {
      if (_isVideoLanguage(other.languageCode)) {
        return '${other.label} (original)';
      }
    }
    return value.label;
  }

  /// Is language ke captions video me nahi hain, YouTube translate karega.
  bool isAutoTranslated(CourseCaptionMode mode) =>
      mode.languageCode.isNotEmpty &&
      captionTracks.value.isNotEmpty &&
      !captionTracks.value.any((code) => code.startsWith(mode.languageCode));

  void _sendCaptionMode() => _command('caption', captionMode.value.name);

  /// Video khulte hi captions dikhane hain ya nahi.
  static bool get captionsOnAtStart =>
      _savedCaptionMode(_captionModeKey) != CourseCaptionMode.off;

  static CourseCaptionMode _savedCaptionMode(String key) {
    if (!Hive.isBoxOpen('userBox')) return CourseCaptionMode.off;
    final saved = Hive.box('userBox').get(key);
    return CourseCaptionMode.values.firstWhere(
      (mode) => mode.name == saved,
      orElse: () => CourseCaptionMode.off,
    );
  }

  // ---------------- Quality ----------------

  void setQuality(String quality) {
    selectedQuality.value = quality;
    _command('quality', quality);
  }

  void refreshState() => _command('state', '');

  // ---------------- Sound (audio track) ----------------

  void setSound(CourseSound value) {
    sound.value = value;
    _soundAskedByUser = true;
    showMessage('Sound: ${soundLabel(value)}');
    _command('sound', value.name);
  }

  bool isSoundAvailable(CourseSound value) =>
      value == CourseSound.original ||
      soundLanguages.value.contains(value.languageCode);

  // ---------------- Double tap seek ----------------

  /// YouTube jaisa: baar baar double tap karne par 10, 20, 30... judta hai.
  void seekRelative(int seconds) {
    final value = _controller.value;
    if (_disposed || !value.isReady) return;

    final continuing = _seekTimer?.isActive ?? false;
    final duration = value.metaData.duration;
    var target =
        (continuing ? _seekTarget : value.position) +
        Duration(seconds: seconds);
    if (target < Duration.zero) target = Duration.zero;
    if (duration > Duration.zero && target > duration) target = duration;
    _seekTarget = target;
    _controller.seekTo(target);

    final sameSide = continuing && seekFeedback.value.sign == seconds.sign;
    seekFeedback.value = sameSide ? seekFeedback.value + seconds : seconds;
    _seekTimer?.cancel();
    _seekTimer = Timer(const Duration(milliseconds: 800), () {
      seekFeedback.value = 0;
    });
  }

  // ---------------- Zoom ----------------

  void setZoom(double scale, Offset offset) {
    if (_disposed || !_scriptInstalled) return;
    final newScale = scale.clamp(1.0, maxZoom).toDouble();
    // Video ke bahar ka kaala hissa na dikhe, isliye pan ki limit.
    final limit = (newScale - 1) / 2;
    zoomOffset = Offset(
      offset.dx.clamp(-limit, limit).toDouble(),
      offset.dy.clamp(-limit, limit).toDouble(),
    );
    zoomScale.value = newScale;
    _sendZoom();
  }

  /// Zoom button: 1x -> 1.5x -> 2x -> 3x -> 1x
  void nextZoomStep() {
    const steps = [1.5, 2.0, 3.0];
    final current = zoomScale.value;
    final next = steps.firstWhere(
      (step) => step > current + 0.05,
      orElse: () => 1.0,
    );
    setZoom(next, zoomOffset * (next / current));
    showZoomMessage();
  }

  void showZoomMessage() =>
      showMessage('Zoom ${zoomScale.value.toStringAsFixed(1)}x');

  /// Ek time par ek hi call jati hai, beech wali positions skip hoti hain.
  /// Isse ungli tez chalane par bhi video nahi atakta.
  Future<void> _sendZoom() async {
    if (_zoomSending) {
      _zoomPending = true;
      return;
    }
    _zoomSending = true;
    do {
      _zoomPending = false;
      final x = (zoomOffset.dx * 100).toStringAsFixed(3);
      final y = (zoomOffset.dy * 100).toStringAsFixed(3);
      final scale = zoomScale.value.toStringAsFixed(4);
      await _run(
        'window.coursePlayer && window.coursePlayer.zoom($scale, $x, $y);',
      );
    } while (_zoomPending && !_disposed);
    _zoomSending = false;
  }

  // ---------------- Common ----------------

  void showMessage(String text) {
    if (_disposed) return;
    _messageTimer?.cancel();
    message.value = text;
    _messageTimer = Timer(const Duration(milliseconds: 1800), () {
      message.value = null;
    });
  }

  void _command(String action, String value) {
    final command = jsonEncode({'action': action, 'value': value});
    _run('window.coursePlayer && window.coursePlayer.command($command);');
  }

  Future<void> _run(String source) async {
    if (_disposed || !_scriptInstalled) return;
    try {
      await _webView?.evaluateJavascript(source: source);
    } catch (e) {
      log('YoutubeHelper js error: $e');
    }
  }

  void dispose() {
    _disposed = true;
    _controller.removeListener(_onPlayerChange);
    _messageTimer?.cancel();
    _seekTimer?.cancel();
    seekFeedback.dispose();
    captionMode.dispose();
    captionLanguage.dispose();
    captionTracks.dispose();
    sound.dispose();
    soundLanguages.dispose();
    soundChecked.dispose();
    videoLanguage.dispose();
    qualityLevels.dispose();
    selectedQuality.dispose();
    playingQuality.dispose();
    videoRatio.dispose();
    zoomScale.dispose();
    controlsVisible.dispose();
    message.dispose();
  }

  // ---------------- JavaScript ----------------

  /// Captions aur quality ka asli kaam. Yahi code iframe ke andar chalta hai,
  /// aur agar wahan na chal paye (purana WebView) to bahar wale page me.
  static const String _coreScript = r'''
  function createCourseCore(getPlayer, send) {
    var timer = null, captionResult = '', captionTracks = [];
    var spokenLanguage = '', sound = 'original', soundResult = '', soundTimer = null, firstTrack = null;
    var LANGUAGES = {
      hindi: { languageCode: 'hi', languageName: 'Hindi' },
      english: { languageCode: 'en', languageName: 'English' }
    };

    function call(name) {
      try {
        var p = getPlayer();
        if (!p || typeof p[name] !== 'function') return undefined;
        return p[name].apply(p, Array.prototype.slice.call(arguments, 1));
      } catch (e) { return undefined; }
    }

    function sendState() {
      var video = document.querySelector('video');
      send({
        ratio: video && video.videoHeight ? video.videoWidth / video.videoHeight : 0,
        levels: call('getAvailableQualityLevels') || [],
        quality: call('getPlaybackQuality') || '',
        captionTracks: captionTracks,
        soundLanguages: soundLanguages(),
        soundChecked: isPlayerLoaded(),
        videoLanguage: videoLanguage(),
        sound: sound,
        soundResult: soundResult,
        captionResult: captionResult
      });
    }

    // Video load hone ke baad hi awaaz ki jaankari pakki hoti hai.
    function isPlayerLoaded() {
      var quality = call('getPlaybackQuality');
      return !!quality && quality !== 'unknown';
    }

    // Captions off hon tab bhi video ki boli gayi language pata chale.
    function readSpokenLanguage() {
      if (spokenLanguage) return;
      try {
        var list = call('getPlayerResponse').captions.playerCaptionsTracklistRenderer.captionTracks;
        var asr = list.filter(function (t) { return t.kind === 'asr'; })[0];
        if (asr) spokenLanguage = shortCode(asr.languageCode);
      } catch (e) {}
    }

    function shortCode(code) { return (code || '').toLowerCase().split('-')[0]; }

    // Har audio track me "hi.4" jaisi id hoti hai: language + type (4 = original).
    function trackInfo(track) {
      var id = '';
      (function scan(value, depth) {
        if (!value || depth > 3) return;
        Object.keys(value).forEach(function (key) {
          if (id) return;
          var v;
          try { v = value[key]; } catch (e) { return; }
          if (typeof v === 'string' && /^[a-z]{2,3}(-[a-z0-9]+)*\.\d+/i.test(v)) id = v;
          else if (v && typeof v === 'object') scan(v, depth + 1);
        });
      })(track, 0);
      var parts = id.split('.');
      return { track: track, language: shortCode(parts[0]), type: parseInt(parts[1], 10) || 0 };
    }

    function audioTracks() {
      var list = call('getAvailableAudioTracks');
      if (!Array.isArray(list)) return [];
      if (!firstTrack) firstTrack = call('getAudioTrack') || null;
      return list.map(trackInfo);
    }

    function soundLanguages() {
      readSpokenLanguage();
      var codes = audioTracks().map(function (t) { return t.language; }).concat(spokenLanguage);
      return codes.filter(function (code, i) { return code && codes.indexOf(code) === i; });
    }

    function videoLanguage() {
      readSpokenLanguage();
      var original = audioTracks().filter(function (t) { return t.type === 4; })[0];
      return (original && original.language) || spokenLanguage;
    }

    function setSound(value) {
      clearTimeout(soundTimer);
      var previous = sound;
      sound = value;
      soundResult = '';
      var language = LANGUAGES[value], tries = 0;
      (function attempt() {
        var tracks = audioTracks();
        var original = tracks.filter(function (t) { return t.type === 4; })[0];
        var target;
        if (!language) {
          target = original ? original.track : firstTrack;
          if (previous === 'original' && !target) return;
        } else {
          // 2 = descriptive audio, use nahi lena.
          var matches = tracks.filter(function (t) { return t.language === language.languageCode && t.type !== 2; });
          var best = matches.filter(function (t) { return t.type === 4; })[0] || matches[0];
          target = best && best.track;
        }
        if (target) {
          var current = trackInfo(call('getAudioTrack')), wanted = trackInfo(target);
          var same = target === current.track ||
            (wanted.language && wanted.language === current.language && wanted.type === current.type);
          if (!same) call('setAudioTrack', target);
          soundResult = 'ok';
          setTimeout(sendState, 1000);
          return;
        }
        // Video pehle se isi language me hai to original hi sahi hai.
        if (language && spokenLanguage === language.languageCode) { soundResult = 'ok'; sendState(); return; }
        if (++tries >= 12) { soundResult = language ? 'none' : ''; sendState(); return; }
        soundTimer = setTimeout(attempt, 500);
      })();
    }

    function pickTrack(mode) {
      var list = call('getOption', 'captions', 'tracklist', { includeAsr: true });
      if (!Array.isArray(list) || !list.length) return null;
      captionTracks = list.map(function (t) { return t.languageCode || ''; });

      function find(test) { return list.filter(test)[0]; }
      function isAsr(t) { return t.kind === 'asr'; }

      // asr track ki language = video me boli gayi language
      var asr = find(isAsr);
      if (asr) spokenLanguage = shortCode(asr.languageCode);
      var spoken = asr
        ? find(function (t) { return !isAsr(t) && t.languageCode === asr.languageCode; }) || asr
        : list[0];
      var language = LANGUAGES[mode];
      if (!language) return spoken;

      // Pehle us language ke asli captions, na ho to YouTube se translate.
      function isWanted(t) { return (t.languageCode || '').toLowerCase().indexOf(language.languageCode) === 0; }
      var ready = find(function (t) { return isWanted(t) && !isAsr(t); }) || find(isWanted);
      return ready || Object.assign({}, spoken, { translationLanguage: language });
    }

    function setCaption(mode) {
      clearTimeout(timer);
      captionResult = '';
      if (mode === 'off') {
        var turnOff = function () {
          call('setOption', 'captions', 'track', {});
          call('unloadModule', 'captions');
        };
        turnOff();
        // Video shuru hote waqt YouTube captions dobara laga sakta hai.
        timer = setTimeout(turnOff, 1500);
        return;
      }
      call('loadModule', 'captions');
      var tries = 0;
      (function attempt() {
        var track = pickTrack(mode);
        if (track) {
          call('setOption', 'captions', 'track', track);
          captionResult = 'ok';
          sendState();
          // Module load hote hi YouTube apna default laga sakta hai, ek baar phir set.
          timer = setTimeout(function () { call('setOption', 'captions', 'track', track); }, 1500);
          return;
        }
        if (++tries >= 16) {
          captionResult = 'none';
          sendState();
          return;
        }
        timer = setTimeout(attempt, 500);
      })();
    }

    var ORDER = ['highres', 'hd2880', 'hd2160', 'hd1440', 'hd1080', 'hd720', 'large', 'medium', 'small', 'tiny'];
    var qualityTimer = null;

    // Chuni hui quality is video me na ho to usse neeche wali sabse achhi lagti hai.
    function bestMatch(quality, levels) {
      var available = ORDER.filter(function (q) { return levels.indexOf(q) >= 0; });
      var lower = available.filter(function (q) { return ORDER.indexOf(q) >= ORDER.indexOf(quality); });
      return lower[0] || available[available.length - 1];
    }

    function setQuality(quality) {
      clearTimeout(qualityTimer);
      var tries = 0;
      (function attempt() {
        var target = quality === 'auto' ? 'auto' : bestMatch(quality, call('getAvailableQualityLevels') || []);
        if (!target && ++tries < 20) { qualityTimer = setTimeout(attempt, 500); return; }
        if (!target) return;
        call('setPlaybackQualityRange', target, target);
        call('setPlaybackQuality', target);
        setTimeout(sendState, 1000);
        setTimeout(sendState, 4000);
      })();
    }

    return function (command) {
      if (command.action === 'caption') setCaption(command.value);
      else if (command.action === 'quality') setQuality(command.value);
      else if (command.action === 'sound') setSound(command.value);
      else sendState();
    };
  }
''';

  /// YouTube iframe ke andar chalne wali script.
  static const String _frameScript =
      '''
(function () {
  if (window.__courseBridge || location.pathname.indexOf('/embed/') !== 0) return;
  window.__courseBridge = true;
  $_coreScript
  var run = createCourseCore(
    function () {
      return document.getElementById('movie_player') || document.querySelector('.html5-video-player');
    },
    function (state) { window.parent.postMessage('course:state:' + JSON.stringify(state), '*'); }
  );
  // Video ka size pata chalte hi ya badalte hi Flutter ko batao.
  ['loadedmetadata', 'resize'].forEach(function (name) {
    document.addEventListener(name, function () { run({ action: 'state' }); }, true);
  });
  // Zoom me sirf video bada hota hai. Captions video ke upar alag layer me
  // hain, isliye apni jagah aur apne size me hi rehte hain (YouTube jaisa).
  function zoomVideo(view) {
    var video = document.querySelector('video');
    if (!video) return;
    if (view.scale > 1) {
      video.style.setProperty('will-change', 'transform');
      video.style.setProperty('transform-origin', '50% 50%', 'important');
      video.style.setProperty('transform', 'translate(' + view.x + 'vw,' + view.y + 'vh) scale(' + view.scale + ')', 'important');
    } else {
      ['will-change', 'transform-origin', 'transform'].forEach(function (name) { video.style.removeProperty(name); });
    }
  }
  window.addEventListener('message', function (e) {
    if (e.source !== window.parent || typeof e.data !== 'string') return;
    if (e.data.indexOf('course:zoom:') === 0) { zoomVideo(JSON.parse(e.data.slice(12))); return; }
    if (e.data.indexOf('course:command:') !== 0) return;
    window.parent.postMessage('course:ack', '*');
    run(JSON.parse(e.data.slice(15)));
  });
})();
''';

  /// youtube_player_flutter ke apne page me chalne wali script.
  static const String _pageScript =
      '''
(function () {
  if (window.coursePlayer) return;
  $_coreScript
  var frameReady = false;
  function frame() { return document.getElementById('player'); }
  function toFlutter(state) { window.flutter_inappwebview.callHandler('CoursePlayerState', state); }
  var runHere = createCourseCore(function () { return window.player; }, toFlutter);

  window.addEventListener('message', function (e) {
    var f = frame();
    if (!f || e.source !== f.contentWindow || typeof e.data !== 'string') return;
    if (e.data === 'course:ack') {
      if (!frameReady) { frameReady = true; applyZoom(); }
    }
    else if (e.data.indexOf('course:state:') === 0) toFlutter(JSON.parse(e.data.slice(13)));
  });

  var NO_ZOOM = { scale: 1, x: 0, y: 0 };
  // zoomView = user ka zoom, view = jo poore player par lagta hai.
  var zoomView = NO_ZOOM, view = NO_ZOOM, hd = false;

  function applyZoom() {
    var f = frame();
    if (frameReady && f && f.contentWindow) {
      f.contentWindow.postMessage('course:zoom:' + JSON.stringify(zoomView), '*');
      view = NO_ZOOM;
    } else {
      // Purana WebView: andar script nahi chali, to poora player zoom karo.
      view = zoomView;
    }
    layout();
  }

  // YouTube player ke size ke hisaab se bhi quality chunta hai. User HD chune to
  // player ko andar se 1080p ke size ka banate hain aur screen par fit karte hain.
  function renderRatio() {
    if (!hd) return 1;
    return Math.min(3, Math.max(1, 1080 / (window.innerHeight * (window.devicePixelRatio || 1))));
  }

  function layout() {
    var f = frame(), w = window.innerWidth, h = window.innerHeight;
    if (!f || !w || !h) return;
    var ratio = renderRatio(), plain = ratio === 1 && view.scale === 1;
    var width = ratio === 1 ? '' : w * ratio + 'px', height = ratio === 1 ? '' : h * ratio + 'px';
    if (f.style.width !== width) f.style.width = width;
    if (f.style.height !== height) f.style.height = height;
    var left = (w - w * view.scale) / 2 + view.x / 100 * w;
    var top = (h - h * view.scale) / 2 + view.y / 100 * h;
    f.style.transformOrigin = '0 0';
    f.style.willChange = plain ? '' : 'transform';
    f.style.transform = plain ? '' : 'translate(' + left + 'px,' + top + 'px) scale(' + view.scale / ratio + ')';
  }
  window.addEventListener('resize', layout);

  window.coursePlayer = {
    command: function (command) {
      var f = frame();
      if (command.action === 'quality') { hd = /^h/.test(command.value); layout(); }
      if (f && f.contentWindow) f.contentWindow.postMessage('course:command:' + JSON.stringify(command), '*');
      if (!frameReady) setTimeout(function () { if (!frameReady) runHere(command); }, 700);
    },
    zoom: function (scale, x, y) {
      zoomView = { scale: scale, x: x, y: y };
      applyZoom();
    }
  };
})();
''';

  /// YouTube ke quality naam -> user ko dikhne wala label.
  static final Map<String, String> qualityLabels = UnmodifiableMapView({
    'auto': 'Auto',
    'highres': '4320p (8K)',
    'hd2880': '2880p (5K)',
    'hd2160': '2160p (4K)',
    'hd1440': '1440p HD',
    'hd1080': '1080p HD',
    'hd720': '720p HD',
    'large': '480p',
    'medium': '360p',
    'small': '240p',
    'tiny': '144p',
  });
}
