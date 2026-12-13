<div align="center">

  <img src="WeatherDock/Assets.xcassets/AppIcon.appiconset/Icon-full-1024.png" width="128" alt="WeatherDock app icon" />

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
> Everything is free. There is no paywall, no account and no API key to get. Air quality from WAQI is the one optional extra — it needs a free token you create yourself (see [Data sources](#data-sources)). Without one, air quality uses Open-Meteo CAMS instead.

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

Animated RainViewer radar frames with play/pause and a frame slider, centred on your location or city.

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
- Optional WAQI token, launch at login

Settings → **Appearance**:

- Menu bar button: temperature, temperature unit (°F/°C), short description, city, feels-like, humidity, wind, AQI
- Popover sections: charts, hourly strip, daily forecast, radar, air quality
- Default chart metric, accent colour, popover width (400–760 pt)

---

## Data sources

| Data | Source | Key needed |
| --- | --- | --- |
| Weather forecast | [Open-Meteo](https://open-meteo.com) | No |
| City search | [Open-Meteo geocoding](https://open-meteo.com) | No |
| Air quality | [WAQI](https://waqi.info) with your token, else Open-Meteo CAMS | Optional |
| Rain radar | [RainViewer](https://www.rainviewer.com), tiles © OpenStreetMap contributors | No |

### Adding a WAQI token (optional)

1. Create a free token at [aqicn.org/data-platform/token](https://aqicn.org/data-platform/token)
2. Paste it in Settings → General → Services

Without a token, air quality comes from Open-Meteo CAMS and is labelled as such in the popover.

> [!WARNING]
> Do not use the WAQI `demo` token. It ignores the requested location and always returns Shanghai. WeatherDock ignores it too and falls back to CAMS.

---

## Requirements

- macOS 26 or later
- Xcode 26 or later to build

---

## Build from source

```bash
git clone https://github.com/wiggly-sheets/WeatherDock.git
cd WeatherDock
xcodebuild -project WeatherDock.xcodeproj -scheme WeatherDock -configuration Debug build
```

Open `WeatherDock.xcodeproj` in Xcode to run it. Set your own Development Team under Signing if the bundled team does not match your certificate.

---

## License

MIT. Copyright © 2022 Aleksandr Stepanischev (original WeatherDock). See [LICENSE](LICENSE).

Weather data by Open-Meteo. Air quality by WAQI / Open-Meteo CAMS. Radar by RainViewer.
