// Prefs the Solitude Zen theme needs. Zen reads user.js at every start and
// applies each line over prefs.js, so these win over whatever the UI last set.
// Only the two below are owned here; every other pref in the profile stays
// yours, including which theme is active.

// The chrome follows the system colour scheme, and under Wayland "the system"
// means the xdg-desktop-portal Settings interface. The Hyprland portal backend
// does not implement Settings, so with no other backend installed there is
// nothing to answer and the chrome falls back to light over dark content.
// packages/pacman.txt installs xdg-desktop-portal-gtk to supply that answer;
// this pref makes the browser dark even before it, and on any machine where
// the portal is missing or slow to start.
//
// This is the whole of the dark switch. browser.theme.toolbar-theme looks like
// the obvious lever and is not one: Firefox derives it from whichever theme
// add-on is active and rewrites it, so setting it here does nothing.
user_pref("ui.systemUsesDarkTheme", 1);

// userChrome.css is not read at all without this, and it defaults to false.
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
