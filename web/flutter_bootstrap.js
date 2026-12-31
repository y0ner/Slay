{{flutter_js}}
{{flutter_build_config}}

// Sin `serviceWorkerSettings` a propósito: el service worker que genera
// Flutter recarga la página al activarse y chocaría con `sw.js` en un bucle.
_flutter.loader.load({
  config: {
    canvasKitBaseUrl: 'canvaskit/',
  },
});
