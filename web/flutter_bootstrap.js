{{flutter_js}}
{{flutter_build_config}}

// No service worker: the game always loads fresh files.
_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine();
    const splash = document.getElementById('splash');
    if (splash) splash.remove();
    await appRunner.runApp();
  },
});
