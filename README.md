<img src="docs/images/icon.png" width="96" alt="Mini Crab icon">

# Mini Crab

**Your Claude Code limits in the Mac menu bar, with Clawd typing next to them.**

By **Carl Chen**. A fork of [Claudy Usage](https://github.com/juliobianco/claudy-usage-mac) by Julio Bianco, itself a macOS port of [Enhed/clawd-usage-winwidget](https://github.com/Enhed/clawd-usage-winwidget).

<img src="docs/images/menubar.png" width="480" alt="Menu bar label: Clawd at a keyboard beside the 5-hour and weekly bars">

> A fan project, unaffiliated with Anthropic. Claude and Clawd belong to Anthropic.

## What this fork adds

- Clawd **in the menu bar**: he types while Claude works, waits, sleeps and jumps like in the panel, and wears your skin.
- **Settings → Menu bar:** show or hide him, bigger size, animation Still / Calm / Lively.
- Its own name, icon and bundle id, so it does not replace Claudy Usage.

Everything else is Claudy Usage: 5-hour and weekly limits, live sessions, pace forecast, history charts, token stats, floating widget, skins, sky and weather, English and Brazilian Portuguese. See the [user guide](docs/GUIDE.md).

<p>
  <img src="docs/images/panel-collapsed.png" width="260" alt="Panel with limits, Clawd and sessions">
  <img src="docs/images/panel-details.png" width="260" alt="Expanded panel with history and projects">
</p>

## Build and install

Needs macOS 14 or later, Claude Code logged in, and Xcode (or its command line tools) with Swift 6. There are no prebuilt downloads or Homebrew cask yet.

```sh
git clone https://github.com/kaichn/mini-crab.git
cd mini-crab
APP="/Applications/Mini Crab.app" ./scripts/bundle.sh
open "/Applications/Mini Crab.app"
```

It turns on **Launch at login** the first time. The app is ad-hoc signed and not notarized.

To update: `git pull`, then run the build command again.

## Coming from Claudy Usage

Mini Crab keeps its own settings and history. Running both shows two menu bar items, so quit one and turn off its launch at login.

## Battery

Measured on one Mac while Claude was working, share of one CPU core: Clawd off or Still about 0.5%, Calm about 3%, Lively about 14%. Single readings from an earlier build with a smaller Clawd, so treat them as a guide.

## Privacy

Limits are read with `claude -p "/usage"`, using your existing login. The app reads no Keychain, tokens or API keys, keeps no conversation text and has no analytics. Details in the [guide](docs/GUIDE.md#privacy-and-security).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) and [AUTHORS.md](AUTHORS.md).

## Licence

[MIT](LICENSE), with the original copyright notices kept. Third-party notices: [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
