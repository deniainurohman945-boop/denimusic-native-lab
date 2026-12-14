/* Optional first-party Vercel monitoring. No custom playback events or library data. */
(function () {
  'use strict';
  if (location.protocol !== 'https:' && location.protocol !== 'http:') return;
  // Other hosts are still usable; their nonexistent endpoints cannot affect audio.
  // Allow Vercel custom domains as well as *.vercel.app.
  window.va = window.va || function () { (window.vaq = window.vaq || []).push(arguments); };
  window.si = window.si || function () { (window.siq = window.siq || []).push(arguments); };
  const paths = ['/_vercel/insights/script.js', '/_vercel/speed-insights/script.js'];
  for (const path of paths) {
    const script = document.createElement('script');
    script.src = path;
    script.async = true;
    script.onerror = function () { script.remove(); };
    document.head.appendChild(script);
  }
})();
