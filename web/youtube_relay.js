const u = new URL(location.href);
const videoId = u.searchParams.get('v');

if (!videoId) {
    document.body.innerHTML = '<h2 style="color:white;text-align:center;padding-top:20px;">Missing Video ID (?v=...)</h2>';
}

var tag = document.createElement('script');
tag.src = "https://www.youtube.com/iframe_api";
var firstScriptTag = document.getElementsByTagName('script')[0];
firstScriptTag.parentNode.insertBefore(tag, firstScriptTag);

var player;
var isRelayReady = false;

function onYouTubeIframeAPIReady() {
  console.log("Relay: YouTube API Ready");
  window.player = new YT.Player('player', {
    height: '100%',
    width: '100%',
    videoId: videoId,
    playerVars: {
      'autoplay': 0,
      'controls': 1,
      'rel': 0,
      'origin': location.origin,
      'enablejsapi': 1,
      'modestbranding': 1,
      'playsinline': 1
    },
    events: {
      'onReady': onPlayerReady,
      'onStateChange': onPlayerStateChange,
      'onError': onPlayerError
    }
  });
}

function onPlayerReady(event) {
  console.log("Relay: Player Ready");
  isRelayReady = true;
  sendMessageToFlutter({ event: 'onReady' });
}

function onPlayerStateChange(event) {
  console.log("Relay: State Change:", event.data);
  sendMessageToFlutter({ event: 'onStateChange', info: event.data });
}

function onPlayerError(event) {
  console.error("Relay: Player Error:", event.data);
  sendMessageToFlutter({ event: 'onError', info: event.data });
}

function sendMessageToFlutter(data) {
  // 1. Flutter InAppWebView Handler (Windows/Mobile)
  if (window.flutter_inappwebview && window.flutter_inappwebview.callHandler) {
    window.flutter_inappwebview.callHandler('onYouTubeMessage', data);
  }

  // 2. Standard Web PostMessage (Web platform)
  // We send a stringified JSON for maximum reliability on Web
  const payload = {
    'type': 'YOUTUBE_RELAY',
    'data': data
  };

  try {
    window.parent.postMessage(JSON.stringify(payload), "*");
  } catch (e) {
    console.error("Relay: Failed to post message:", e);
  }
}

// Time update loop back to Flutter
setInterval(function() {
  if (window.player && window.player.getCurrentTime) {
    sendMessageToFlutter({
      event: 'onTimeUpdate',
      info: { currentTime: window.player.getCurrentTime() }
    });
  }
}, 200);

// Listen for direct commands from parent window (Flutter Web)
window.addEventListener("message", function(event) {
    try {
        let data;
        if (typeof event.data === 'string') {
            data = JSON.parse(event.data);
        } else {
            data = event.data;
        }

        if (data && data.type === 'FLUTTER_COMMAND') {
            console.log("Relay: Received Command ->", data.func);
            if (window.player && typeof window.player[data.func] === 'function') {
                window.player[data.func]();
            } else {
                console.warn("Relay: Player not ready for command:", data.func);
            }
        }
    } catch (e) {
        // Not for us
    }
});
