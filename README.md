<div align="center">

  <img src="docs/icon-512.png" width="128" alt="WeatherDock app icon" />

  <h1>WeatherDock</h1>

  <p><b>Weather in your menu bar.</b></p>

  <p>
    Current conditions, charts, rain radar and air quality — one click away.<br/>
    No account, no API key, no paywall.
  </p>

<p>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/wiggly-sheets/WeatherDock?color=blue" alt="License: MIT" /></a>
  <img src="https://img.shields.io/badge/macOS-26%2B-black" alt="macOS 26 or later" />
  <img src="https://img.shields.io/badge/%20-free%20%26%20open%20source-2EA043" alt="Free and open source" />
</p>

  <p>
    <a href="#features"><b>Features</b></a>
    &nbsp;·&nbsp;
    <a href="#data-sources"><b>Data sources</b></a>
    &nbsp;·&nbsp;
    <a href="#build-from-source"><b>Build from source</b></a>
    &nbsp;·&nbsp;
    <a href="#license"><b>License</b></a>
  </p>

</div>

---

WeatherDock is a menu bar weather app for macOS. Click the temperature in your menu bar and the popover shows current conditions, forecast charts, an animated rain radar, the 7-day forecast and air quality.

This is a fork of the original open-source [WeatherDock](https://github.com/AlexStepanischev/WeatherDock) by Aleksandr Stepanischev, updated for macOS 26 with Liquid Glass, new data sources and charts. The original used WeatherKit and the OpenWeather API; this fork does not.

> [!NOTE]
> Everything is free. There is no paywall, no account and no API key to get — weather, air quality and radar all work out of the box.

---

## Features

### At a glance

- Temperature, weather icon, description and city in the menu bar
- Current conditions: humidity, wind and gusts, pressure, UV index, dew point, cloud cover, precipitation, sunrise and sunset
- Feels-like temperature

### Charts

Swift Charts graphs for the next 48 hours, switchable between:

- **Temperature** — area and line chart with precipitation probability bars
- **Precipitation** — chance (%) bars with amount (mm) line
- **Wind**, **Humidity**, **UV index** — area and line charts

The chart scrolls sideways through all 48 hours. Hover or click to inspect any hour. A daily temperature range chart shows the week's min–max at a glance.

### Rain radar

Animated RainViewer radar with play/pause, frame slider, Local/Regional/Wide zoom presets and an optional satellite (cloud) layer that can run alongside the rain layer.

### 7-day forecast

- Daily rows with icon, precipitation chance and a temperature range bar scaled to the week
- Click a day for details: feels-like range, sunrise/sunset, precipitation, wind, UV and pressure

### Air quality

- US AQI value with category (Good → Hazardous) and dominant pollutant
- Per-pollutant values: PM2.5, PM10, CO, O₃, NO₂, SO₂, NH₃
- Source and station name shown, so you always know where the numbers come from

### Customisation

Settings → **General**:

- Imperial or metric units, wind unit (automatic, km/h, m/s, mph), pressure unit (inHg, mmHg, hPa), 12/24-hour time
- Refresh interval: 15 minutes, 30 minutes, 1 hour or 3 hours
- Launch at login

Settings → **Appearance**:

- Menu bar button: temperature, temperature unit (°F/°C), short description, city, feels-like, humidity, wind, AQI
- Menu bar icon style: SF Symbols, Nerd Font weather glyphs (subset bundled with the app), or filled multicolour SF Symbols
- Popover sections: charts, hourly strip, daily forecast, radar, air quality
- Default chart metric, accent colour, popover width (400–760 pt)

---

## Data sources

| Data | Source | Key needed |
| --- | --- | --- |
| Weather forecast | [Open-Meteo](https://open-meteo.com) | No |
| City search | [Open-Meteo geocoding](https://open-meteo.com) | No |
| Air quality | [Open-Meteo CAMS](https://open-meteo.com) | No |
| Rain radar | [RainViewer](https://www.rainviewer.com), tiles © OpenStreetMap contributors | No |

---

## Requirements

- macOS 26 or later
- Xcode 26 or later to build

---

## Install with Homebrew

```bash
brew tap wiggly-sheets/homebrew-tap
brew trust wiggly-sheets/homebrew-tap
brew install --cask weatherdock
```

WeatherDock is ad-hoc signed and not notarized. If macOS blocks the first launch, right-click the app and choose Open, or run `xattr -dr com.apple.quarantine /Applications/WeatherDock.app` for apps from sources you trust.

## Updating

```bash
brew upgrade --cask weatherdock
```

Releases are published by tagging `vX.Y.Z` (see `make release` in the Makefile). The tap picks up each new release automatically.

## Build from source

```bash
git clone https://github.com/wiggly-sheets/WeatherDock.git
cd WeatherDock
xcodebuild -project WeatherDock.xcodeproj -scheme WeatherDock -configuration Debug build
```

Open `WeatherDock.xcodeproj` in Xcode to run it. Set your own Development Team under Signing if the bundled team does not match your certificate.

`WeatherDock.xcodeproj` is generated from `project.yml` with XcodeGen. The generated project is committed, so normal builds need no extra tool. Edit the spec, run `make project`, and commit both. XcodeGen is required only to regenerate: `brew install xcodegen`.

---

## License

MIT. Copyright © 2022 Aleksandr Stepanischev (original WeatherDock). See [LICENSE](LICENSE).

Weather data and air quality by Open-Meteo (CAMS). Radar by RainViewer. Menu bar Nerd Font glyphs: Symbols Nerd Font, subset bundled under WeatherDock/Fonts (SIL OFL 1.1, see https://github.com/ryanoasis/nerd-fonts).
