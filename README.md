<img src="docs/images/icon.png" width="96" alt="Mini Crab icon">

# Mini Crab

Your Claude Code limits in the Mac menu bar, with Clawd typing next to them.
<img src="docs/images/menubar.png" width="420" alt="Clawd at a keyboard beside the 5-hour and weekly bars">

- 5-hour and weekly limits at a glance, with live sessions and history in the panel.
- Clawd types while Claude works, and wears the skin you pick.
- Notification cards with Clawd and the live sky when a session waits for you or a limit resets.
- An estimate of what your tokens would cost at API prices.

## Screenshots

Made-up demo data.

<p>
  <img src="docs/images/panel-details.png" width="300" alt="The panel: limits, sessions, history, API price estimate">
  <img src="docs/images/panel-week.png" width="300" alt="The panel showing the last 7 days">
  <img src="docs/images/panel-collapsed.png" width="300" alt="The compact panel">
</p>

## App icons

Twelve to choose from in **Settings → Look**, at the keyboard or away from it.

<img src="docs/images/icons.png" width="520" alt="Twelve app icons: Classic, Music, Party, Holidays, Royal, Code, Cool, Sleepy, Angel, Kitty, Gentleman and Frosty">

## Install

Needs macOS 14+ and Claude Code logged in.

**Homebrew:**

```sh
brew trust --cask kaichn/tap/mini-crab   # Homebrew asks this for taps outside its own
brew install --cask kaichn/tap/mini-crab
```

To update: `brew upgrade --cask mini-crab`.

**Download:** or get the zip from the [latest release](https://github.com/kaichn/mini-crab/releases/latest), unzip it and move **Mini Crab** to Applications. It is signed and notarized by Apple, so it opens like any other app.

**Or build it** (needs Xcode or its command line tools):

```sh
git clone https://github.com/kaichn/mini-crab.git
cd mini-crab
APP="/Applications/Mini Crab.app" ./scripts/bundle.sh
open "/Applications/Mini Crab.app"
```

More in the [user guide](docs/GUIDE.md).

## Credits

A fork of [Claudy Usage](https://github.com/juliobianco/claudy-usage-mac) by Julio Bianco, a port of [clawd-usage-winwidget](https://github.com/Enhed/clawd-usage-winwidget) by Enhed. Typing animation from [clawd-usage-mac](https://github.com/fl03er/clawd-usage-mac) by fl03er.

[MIT](LICENSE) ([third-party notices](THIRD_PARTY_NOTICES.md)). A fan project: Claude and Clawd belong to Anthropic.
