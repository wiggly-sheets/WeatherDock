import SwiftUI
import MapKit

struct RadarView: View {
    @AppStorage("radarZoom") private var radarZoom = "regional"
    @AppStorage("radarShowRain") private var showRain = true
    @AppStorage("radarShowSatellite") private var showSatellite = false
    @State private var maps: RadarMaps?
    @State private var frameIndex = 0
    @State private var isPlaying = false
    @State private var loadFailed = false
    @State private var playTask: Task<Void, Never>?

    private var satelliteLayer: String {
        let lon = WeatherData.shared.longitude
        if lon < -130 { return "GOES-West_ABI_GeoColor" }
        if lon > 60 { return "Himawari_AHI_Band3_Red_Visible_1km" }
        return "GOES-East_ABI_GeoColor"
    }

    private var span: Double {
        switch radarZoom {
        case "local": return 1.2
        case "wide": return 10
        default: return 4.5
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Rain radar")
                    .font(.headline)
                Spacer()
                Text("RainViewer")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)

            VStack(alignment: .leading, spacing: 6) {
                Picker("Zoom", selection: $radarZoom) {
                    Text("Local").tag("local")
                    Text("Regional").tag("regional")
                    Text("Wide").tag("wide")
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: .infinity)
                HStack(spacing: 16) {
                    Toggle("Rain", isOn: $showRain)
                        .controlSize(.mini)
                    Toggle("Satellite", isOn: $showSatellite)
                        .controlSize(.mini)
                    Spacer()
                }
                if showSatellite {
                    Text("Satellite cloud imagery: NASA GIBS, latest available")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .font(.caption)
            .padding(.horizontal, 14)
            .onChange(of: showRain) { if !showRain && !showSatellite { showRain = true } }
            .onChange(of: showSatellite) { if !showRain && !showSatellite { showRain = true } }

            if let maps, !maps.frames.isEmpty {
                RadarMapView(
                    host: maps.host,
                    frame: maps.frames.isEmpty ? nil : maps.frames[min(frameIndex, maps.frames.count - 1)],
                    satelliteLayer: satelliteLayer,
                    showRain: showRain,
                    showSatellite: showSatellite,
                    span: span,
                    latitude: WeatherData.shared.latitude,
                    longitude: WeatherData.shared.longitude
                )
                .frame(height: 260)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 14)

                HStack(spacing: 8) {
                    Button { togglePlay() } label: {
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    }
                    .buttonStyle(.glass)
                    .help(isPlaying ? "Pause" : "Play")
                    .accessibilityLabel(isPlaying ? "Pause radar animation" : "Play radar animation")
                    Slider(value: Binding(
                        get: { Double(frameIndex) },
                        set: { frameIndex = Int($0) }
                    ), in: 0...Double(max(maps.frames.count - 1, 1)), step: 1)
                    Text(frameDate(maps))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 118, alignment: .trailing)
                }
                .padding(.horizontal, 14)
            } else if loadFailed {
                ContentUnavailableView("Radar unavailable", systemImage: "cloud.slash", description: Text("RainViewer frames could not be loaded."))
                    .frame(height: 120)
            } else {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Loading radar frames…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 90)
            }
        }
        .padding(.vertical, 4)
        .task { await load() }
        .onDisappear { stopPlay() }
    }

    private func frameDate(_ maps: RadarMaps) -> String {
        guard !maps.frames.isEmpty else { return "" }
        let frame = maps.frames[min(frameIndex, maps.frames.count - 1)]
        return Date(timeIntervalSince1970: TimeInterval(frame.time)).formatted(date: .omitted, time: .shortened)
    }

    private func load() async {
        do {
            maps = try await WeatherAPI.radarMaps()
            frameIndex = max(maps!.frames.count - 1, 0)
        } catch {
            maps = nil
            loadFailed = true
        }
    }

    private func togglePlay() {
        isPlaying ? stopPlay() : startPlay()
    }

    private func startPlay() {
        guard let maps, maps.frames.count > 1 else { return }
        isPlaying = true
        playTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(800))
                if Task.isCancelled { break }
                frameIndex = (frameIndex + 1) % maps.frames.count
            }
        }
    }

    private func stopPlay() {
        isPlaying = false
        playTask?.cancel()
        playTask = nil
    }
}

private struct RadarMapView: NSViewRepresentable {
    var host: String
    var frame: RadarFrame?
    var satelliteLayer: String
    var showRain: Bool
    var showSatellite: Bool
    var span: Double
    var latitude: Double
    var longitude: Double

    func makeNSView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.isScrollEnabled = false
        map.isZoomEnabled = false
        map.isRotateEnabled = false
        map.isPitchEnabled = false
        map.showsTraffic = false
        map.showsBuildings = false
        let center = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        map.setRegion(MKCoordinateRegion(center: center, span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)), animated: false)
        let annotation = MKPointAnnotation()
        annotation.coordinate = center
        map.addAnnotation(annotation)
        let c = context.coordinator
        c.rainOverlay.host = host
        c.rainOverlay.path = frame?.path ?? ""
        c.satelliteOverlay.layer = satelliteLayer
        c.lastShowRain = showRain
        c.lastShowSatellite = showSatellite
        if showSatellite { map.addOverlay(c.satelliteOverlay, level: .aboveRoads) }
        if showRain { map.addOverlay(c.rainOverlay, level: .aboveRoads) }
        return map
    }

    func updateNSView(_ map: MKMapView, context: Context) {
        let c = context.coordinator
        c.rainOverlay.path = frame?.path ?? ""
        c.satelliteOverlay.layer = satelliteLayer
        if c.lastShowRain != showRain || c.lastShowSatellite != showSatellite {
            map.removeOverlays(map.overlays.filter { $0 is MKTileOverlay })
            if showSatellite { map.addOverlay(c.satelliteOverlay, level: .aboveRoads) }
            if showRain { map.addOverlay(c.rainOverlay, level: .aboveRoads) }
            c.lastShowRain = showRain
            c.lastShowSatellite = showSatellite
        }
        let center = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        let spanChanged = abs(map.region.span.latitudeDelta - span) > 0.01
        if map.centerCoordinate.latitude != latitude || map.centerCoordinate.longitude != longitude || spanChanged {
            map.setRegion(MKCoordinateRegion(center: center, span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)), animated: false)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        let rainOverlay = RadarTileOverlay(style: "/2/1_1.png")
        let satelliteOverlay = GIBSTileOverlay()
        var lastShowRain = true
        var lastShowSatellite = false
    }
}

private final class RadarTileOverlay: MKTileOverlay {
    var host = "https://tilecache.rainviewer.com"
    var path = ""
    var style: String

    init(style: String) {
        self.style = style
        super.init(urlTemplate: nil)
        tileSize = CGSize(width: 256, height: 256)
        minimumZ = 0
        maximumZ = 12
        canReplaceMapContent = false
    }

    override func url(forTilePath tile: MKTileOverlayPath) -> URL {
        URL(string: "\(host)\(path)/256/\(tile.z)/\(tile.x)/\(tile.y)\(style)")!
    }
}


private final class GIBSTileOverlay: MKTileOverlay {
    var layer = "GOES-East_ABI_GeoColor"

    override init(urlTemplate: String? = nil) {
        super.init(urlTemplate: nil)
        tileSize = CGSize(width: 256, height: 256)
        minimumZ = 0
        maximumZ = 7
        canReplaceMapContent = false
    }

    override func url(forTilePath tile: MKTileOverlayPath) -> URL {
        URL(string: "https://gibs.earthdata.nasa.gov/wmts/epsg3857/best/\(layer)/default/GoogleMapsCompatible_Level7/\(tile.z)/\(tile.y)/\(tile.x).png")!
    }
}
