# Changelog

All notable changes to this fork of WeatherDock are documented here.
Based on the original WeatherDock by Aleksandr Stepanischev:
https://github.com/AlexStepanischev/WeatherDock

## [Unreleased]

## [3.0.0] - 2026-12-13

### Added

- Open-Meteo forecast and city geocoding with no API key, on macOS 26 with Liquid Glass controls.
- Swift Charts graphs for temperature, precipitation, wind, humidity and UV, with a per-day chart and hourly breakdown in the full day view.
- Animated RainViewer rain radar in the popover.
- Air quality from Open-Meteo CAMS with AQI category, dominant pollutant and per-pollutant values.
- Location dropdown with My Location, saved places and one-off city search.
- Menu bar icon styles: SF Symbols, bundled Nerd Font weather glyphs, or filled multicolour SF Symbols, plus menu bar fields for feels-like, humidity, wind and air quality.
- Customisation for units, refresh interval, accent colour, popover width and popover sections.

### Changed

- Daily forecast rows span the popover width with dense inline details (feels-like, precipitation, wind, gusts, UV, sunrise, sunset). Clicking a day opens the full day view.
- Launch at login uses the built-in ServiceManagement framework; the LaunchAtLogin package dependency is gone.
- The app now requires macOS 26 and builds through the shared estate Makefile, changelog and tag-driven release workflow.

### Removed

- WeatherKit and the OpenWeather API, including the keys.plist API key requirement.
- The WAQI token setting and client; air quality uses Open-Meteo CAMS only.
- The Donate tab. No paywall remains.

