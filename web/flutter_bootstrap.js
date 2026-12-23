{{flutter_js}}
{{flutter_build_config}}

(async function () {
  // Older builds registered Flutter's generated service worker with a
  // cache-first strategy. Remove any leftover registration/cache so a
  // returning visitor cannot stay stuck on an old main.dart.js bundle.
  try {
    if ('serviceWorker' in navigator) {
      var registrations = await navigator.serviceWorker.getRegistrations();
      await Promise.all(registrations.map(function (r) { return r.unregister(); }));
    }
    if (window.caches) {
      var keys = await caches.keys();
      await Promise.all(keys.map(function (key) { return caches.delete(key); }));
    }
  } catch (_) {}

  // CanvasKit is shipped inside /canvaskit by the build. Loading it from
  // our own origin avoids the long (and sometimes blocked) download from
  // Google's CDN before the first screen can appear.
  _flutter.loader.load({
    config: {
      canvasKitBaseUrl: 'canvaskit/',
    },
  });
})();
