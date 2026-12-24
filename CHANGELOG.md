# Changelog

All notable changes to this fork of WeatherDock are documented here.
Based on the original WeatherDock by Aleksandr Stepanischev:
https://github.com/AlexStepanischev/WeatherDock

## [Unreleased]

### Changed

- Rain radar now uses LibreWXR instead of RainViewer, restoring 60-minute nowcast frames alongside the past two hours of radar. Current frame shows `Now`, forecast frames show lead time, and the radar shows the forecast range.

## [3.3.0] - 2026-12-22

### Added

- Menu bar icon size and text font customization in Appearance settings.
- Precipitation amount chart.
- Label on the precipitation chance chip.
- Radar legend, satellite infrared view, smooth animation toggle, and always-on snow colors.
- Nowcast frames from RainViewer in the radar.

### Changed

- Default install location is now /Applications.

### Removed

- Old docs (privacy policy, terms of service, screenshots).

### Fixed

- Clicking the menu bar item toggles the popover reliably, and right-clicking closes an open popover before showing the menu.
- Radar refreshes when WeatherData updates, not only on appear.
- Chart y-axis top labels have more room below headings.

## [3.2.2] - 2026-12-14

### Added

- Click a bar in the Daily temperature range chart to see that day's exact low, high and variation.

### Changed

- Daily temperature range chart now sits below the radar and above the 7-day forecast.

- Build is now full Swift Package Manager. `make` builds with `swift build` and assembles bundles by hand with actool and codesign; the generated Xcode project and `project.yml` are removed. Open `Package.swift` in Xcode if needed.

## [3.2.1] - 2026-12-14

### Added

- Full weekday names (Tuesday, not Tue) in the popover daily list and day details.
- Hovering a daily temperature range bar shows the exact low, high and variation in degrees.

### Changed

- The Xcode project is now generated from `project.yml` with XcodeGen. Edit the spec and run `make project`; the generated project is committed so CI needs no extra tool. The shared `WeatherDock` scheme now lives in the repository instead of only in local user data.

### Fixed

- Day detail now shows the same hourly strip as the regular popover; click an hour for its conditions.
- Daily temperature range bars and charts now scale to the actual week range with padding, instead of stretching to a fixed ceiling in winter.
- Forecast chart Y scales now hug the actual data range with a small padding instead of stretching toward a round ceiling.

## [3.2.0] - 2026-12-14

### Fixed

- Forecast charts restyled: smoother monotone curves, gradient area fills, lighter gridlines, and a selection dot on the hovered hour so values are easier to read.

## [3.1.5] - 2026-12-13

### Added

- Theme override in Settings: Auto, Light or Dark.
- Popover background choice in Settings: Liquid Glass, Translucent (blurred see-through, macOS 15 style) or Solid.
- Clicking an hour in the hourly strip opens a popover with that hour's conditions: temperature, feels-like, precipitation and chance, wind, humidity and UV.

### Fixed

- Chart axes now show labelled value ticks (temperature, precipitation, wind, humidity, UV and daily temperatures) so each series reads at a glance.

- Rain radar layer now renders: tile URLs were built from the wrong path value, so every rain tile failed to load. Rain and satellite are now mutually exclusive toggles (satellite is static imagery); in satellite mode the rain timer greys out.
- Chart selection row always shows temperature alongside the other selected stats, even when the Temperature chip is off.
- Multiple chart metrics are visually separated into individual cards so series cannot overlap.
- Daily forecast high temperature now reads “56°” instead of “°56”.
- Opening the popover via accessibility activation no longer crashes on a nil current event.
- Header overflow menu replaced by a separate Quit button.

## [3.1.3] - 2026-12-13

### Fixed

- Multiple chart metrics now render as small multiples, one raw-scale chart per metric with its own fill, instead of normalised overlays whose fill pinched to zero at each series minimum. Precipitation bars use the true 0-100% chance scale.


## [3.1.2] - 2026-12-13

### Fixed

- Chart fill with multiple metrics selected: the anchor series (temperature when selected, otherwise the first selected line metric) now carries the shaded fill under layered lines and precipitation bars, instead of no fill or muddy stacked fills.


## [3.1.1] - 2026-12-13

### Fixed

- Multiple chart metrics selected at once no longer overflow the popover: the chart is constrained to popover width and multi-series mode draws lines only instead of stacked areas.


## [3.1.0] - 2026-12-13

### Added

- Radar zoom presets (Local, Regional, Wide) and a satellite cloud layer from NASA GIBS that can run alongside the animated rain layer.
- Full day view: clicking a day in the 7-day forecast opens that day at full detail with stat tiles, its own hourly chart and an hourly breakdown.
- Deleting saved locations from the location dropdown, including Remove All with automatic fallback to My Location.
- Multi-select chart metrics: tap several chips to overlay series on one chart, or one chip to show only that series.
- Icon Composer app icon with Liquid Glass looks (Default, Dark, Tinted, Clear) on an indigo gradient.

### Changed

- Radar correctness overhaul: frames repaint on animation steps, tiles clamp and crop beyond native zoom instead of blanking, frames refresh when stale, satellite uses the correct GIBS matrix set per layer.
- Clicking outside the popover now closes it.
- Icon type and icon colour are independent settings; SF colour mode uses an overridden palette (slate-blue clouds instead of white) and Nerd Font glyphs tint by condition.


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

