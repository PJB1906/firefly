{{flutter_js}}
{{flutter_build_config}}
_flutter.loader.load({
  onEntrypointLoaded: async (initializer) => {
    window.missionStage?.(2, "Preparing the instruments…");
    const runner = await initializer.initializeEngine();
    window.missionStage?.(3, "Opening Firefly…");
    window.fireflyStarted=true;
    await runner.runApp();
  }
});