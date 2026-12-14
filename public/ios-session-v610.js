(function(){'use strict';
// Audio Session is a progressive enhancement, not a background entitlement.
function configure(){try{if(navigator.audioSession){navigator.audioSession.type='playback';return 'playback';}}catch{}return 'browser default';}
window.DeniIOSAudio={configure};
})();
