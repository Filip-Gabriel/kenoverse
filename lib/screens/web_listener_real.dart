import 'package:web/web.dart' as web;
import 'dart:js_interop';
import 'dart:convert';
import 'package:flutter/foundation.dart';

void setupWebMessageListener(dynamic state) {
  final lyricState = state; 
  
  web.window.addEventListener('message', (web.Event event) {
    final messageEvent = event as web.MessageEvent;
    final rawData = messageEvent.data;
    
    if (rawData == null) return;

    try {
      // On Web, we now strictly use stringified JSON for reliability
      if (rawData.isA<JSString>()) {
        final jsonStr = (rawData as JSString).toDart;
        final decoded = jsonDecode(jsonStr);
        
        if (decoded is Map<String, dynamic> && decoded['type'] == 'YOUTUBE_RELAY') {
          final data = decoded['data'] as Map<String, dynamic>;
          lyricState.onYoutubeMessageFromWeb(data);
        }
      }
    } catch (e) {
      // Ignore parsing errors for non-matching messages
    }
  }.toJS);
}
