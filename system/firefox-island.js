// island-desktop: Firefox defaults for every profile (a person's own settings still win).
// Lets Firefox read chrome/userChrome.css, which ~/.local/bin/paint writes in the wallpaper's colours.
pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
// Less memory: fewer web processes, no spare pre-started one, smaller back/forward cache,
// unload idle tabs when memory gets low.
pref("dom.ipc.processCount", 4);
pref("dom.ipc.processPrelaunch.enabled", false);
pref("browser.sessionhistory.max_total_viewers", 2);
pref("browser.tabs.unloadOnLowMemory", true);
