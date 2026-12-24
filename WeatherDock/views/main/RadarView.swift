import SwiftUI
import MapKit
import ImageIO
import UniformTypeIdentifiers

struct RadarView: View {
    @AppStorage("radarZoom") private var radarZoom = "regional"
    @AppStorage("radarShowRain") private var showRain = true
    @AppStorage("radarShowSatellite") private var showSatellite = false
    @AppStorage("radarSatelliteIR") private var showIR = false
    @AppStorage("radarSmooth") private var smooth = true
    @State private var maps: RadarMaps?
    @State private var frameIndex = 0
    @State private var isPlaying = false
    @State private var loadFailed = false
    @State private var lastLoadedAt: Date?
    @State private var playTask: Task<Void, Never>?

    private var satelliteLayer: String {
        let lon = WeatherData.shared.longitude
        if showIR {
            if lon < -110 { return "GOES-West_ABI_Band13_Clean_Infrared" }
            if lon > 60 { return "Himawari_AHI_Band13_Clean_Infrared" }
            return "GOES-East_ABI_Band13_Clean_Infrared"
        }
        if lon < -110 { return "GOES-West_ABI_GeoColor" }
        if lon > 60 { return "Himawari_AHI_Band13_Clean_Infrared" }
        return "GOES-East_ABI_GeoColor"
    }

    private var tileOptions: String { "\(smooth ? 1 : 0)_1" }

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
                Link("LibreWXR", destination: URL(string: "https://librewxr.net")!)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .help("Radar and nowcast: LibreWXR")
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
                if showRain {
                    HStack(spacing: 16) {
                        Toggle("Smooth", isOn: $smooth)
                            .controlSize(.mini)
                        Spacer()
                    }
                }
                if showSatellite {
                    HStack(spacing: 16) {
                        Toggle("Infrared", isOn: $showIR)
                            .controlSize(.mini)
                        Spacer()
                    }
                    Text(showIR ? "Satellite: infrared, cloud-top temperature (NASA GIBS)" : "Satellite: NASA GIBS (EOSDIS), latest available")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .font(.caption)
            .padding(.horizontal, 14)
            .onChange(of: showRain) {
                if showRain { showSatellite = false }
                else if !showSatellite { showRain = true }
                else { stopPlay() }
            }
            .onChange(of: showSatellite) {
                if showSatellite { showRain = false; stopPlay() }
                else if !showRain { showSatellite = true }
            }

            if let maps {
                RadarMapView(
                    host: maps.host,
                    tileOptions: tileOptions,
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

                if showRain {
                    VStack(alignment: .leading, spacing: 2) {
                        LinearGradient(stops: [
                            .init(color: Color(red: 0x88/255, green: 0xDD/255, blue: 0xEE/255), location: 0),
                            .init(color: Color(red: 0x00/255, green: 0xA3/255, blue: 0xE0/255), location: 0.15),
                            .init(color: Color(red: 0x00/255, green: 0x55/255, blue: 0x88/255), location: 0.3),
                            .init(color: Color(red: 0xFF/255, green: 0xEE/255, blue: 0x00/255), location: 0.45),
                            .init(color: Color(red: 0xFF/255, green: 0xAA/255, blue: 0x00/255), location: 0.55),
                            .init(color: Color(red: 0xFF/255, green: 0x44/255, blue: 0x00/255), location: 0.68),
                            .init(color: Color(red: 0xC1/255, green: 0x00/255, blue: 0x00/255), location: 0.8),
                            .init(color: Color(red: 0xFF/255, green: 0xAA/255, blue: 0xFF/255), location: 0.92),
                            .init(color: .white, location: 1),
                        ], startPoint: .leading, endPoint: .trailing)
                        .frame(height: 6)
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                        .accessibilityLabel("Rain intensity legend, light to heavy")
                        HStack {
                            Text("Light · 15 dBZ")
                            Spacer()
                            Text("Heavy · 55+ dBZ")
                        }
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        Text("Snow shown in separate colors")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 14)
                }

                HStack(spacing: 8) {
                    Button { togglePlay() } label: {
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    }
                    .buttonStyle(.glass)
                    .disabled(!showRain || maps.frames.count < 2)
                    .help(isPlaying ? "Pause" : "Play")
                    .accessibilityLabel(isPlaying ? "Pause radar animation" : "Play radar animation")
                    Slider(value: Binding(
                        get: { Double(frameIndex) },
                        set: { frameIndex = Int($0) }
                    ), in: 0...Double(max(maps.frames.count - 1, 0)), step: 1)
                    .disabled(!showRain || maps.frames.count < 2)
                    Text(frameDate(maps))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 118, alignment: .trailing)
                }
                .padding(.horizontal, 14)
                .opacity(showRain ? 1 : 0.45)

                if showRain, let lead = forecastLead(maps) {
                    Text("Includes forecast up to +\(lead) min")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 14)
                }
            } else if loadFailed {
                VStack(spacing: 8) {
                    ContentUnavailableView("Radar unavailable", systemImage: "cloud.slash", description: Text("LibreWXR frames could not be loaded."))
                    Button("Retry") {
                        loadFailed = false
                        Task { await load(force: true) }
                    }
                    .buttonStyle(.glass)
                }
                .frame(height: 170)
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
        .onChange(of: WeatherData.shared.lastUpdated) {
            Task { await load(refreshIfStale: true) }
        }
        .onAppear {
            if showRain && showSatellite { showSatellite = false }
            Task { await load(refreshIfStale: true) }
        }
        .onDisappear { stopPlay() }
    }

    private func frameDate(_ maps: RadarMaps) -> String {
        guard showRain, !maps.frames.isEmpty else { return "Latest" }
        let index = min(frameIndex, maps.frames.count - 1)
        let frame = maps.frames[index]
        if maps.pastCount > 0, index == maps.pastCount - 1 { return "Now" }
        if index >= maps.pastCount, maps.pastCount > 0 {
            let now = maps.frames[maps.pastCount - 1].time
            return "+\((frame.time - now) / 60)m"
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        formatter.timeZone = TimeZone(secondsFromGMT: WeatherData.shared.utcOffset) ?? .gmt
        return formatter.string(from: Date(timeIntervalSince1970: TimeInterval(frame.time)))
    }

    private func forecastLead(_ maps: RadarMaps) -> Int? {
        guard maps.pastCount > 0, maps.frames.count > maps.pastCount, let last = maps.frames.last else { return nil }
        let lead = (last.time - maps.frames[maps.pastCount - 1].time) / 60
        return lead > 0 ? lead : nil
    }

    private func load(force: Bool = false, refreshIfStale: Bool = false) async {
        if maps != nil, let lastLoadedAt {
            let age = Date.now.timeIntervalSince(lastLoadedAt)
            if !force && age < 240 { return }
            if refreshIfStale && age > 240 {
                // fall through and reload
            } else if !force && refreshIfStale {
                return
            }
        }
        do {
            let loaded = try await WeatherAPI.radarMaps()
            maps = loaded
            lastLoadedAt = Date()
            loadFailed = loaded.frames.isEmpty
            frameIndex = loaded.frames.isEmpty ? 0 : (loaded.pastCount > 0 ? loaded.pastCount - 1 : loaded.frames.count - 1)
            await prefetchCenterTiles(loaded)
        } catch {
            if maps == nil { loadFailed = true }
        }
    }

    private func prefetchCenterTiles(_ maps: RadarMaps) async {
        let lat = WeatherData.shared.latitude
        let lon = WeatherData.shared.longitude
        let z = 7
        let n = Double(1 << z)
        let x = Int(floor((lon + 180) / 360 * n))
        let latRad = lat * .pi / 180
        let y = Int(floor((1 - log(tan(latRad) + 1 / cos(latRad)) / .pi) / 2 * n))
        let urls = maps.frames.map { URL(string: "\(maps.host)\($0.path)/256/\(z)/\(x)/\(y)/2/\(tileOptions).png") }.compactMap { $0 }
        await withTaskGroup(of: Void.self) { group in
            for url in urls {
                group.addTask { _ = try? await URLSession.shared.data(from: url) }
            }
        }
    }

    private func togglePlay() {
        isPlaying ? stopPlay() : startPlay()
    }

    private func startPlay() {
        guard let maps, maps.frames.count > 1, showRain else { return }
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
    var tileOptions: String
    var frame: RadarFrame?
    var satelliteLayer: String
    var showRain: Bool
    var showSatellite: Bool
    var span: Double
    var latitude: Double
    var longitude: Double

    func makeNSView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.isScrollEnabled = false
        map.isZoomEnabled = false
        map.isRotateEnabled = false
        map.isPitchEnabled = false
        map.showsTraffic = false
        map.showsBuildings = false
        let c = context.coordinator
        c.annotation.coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        map.addAnnotation(c.annotation)
        c.rainOverlay = RadarTileOverlay(host: host, path: frame?.path ?? "", options: tileOptions)
        c.rainPath = frame?.path
        c.rainHost = host
        c.rainOptions = tileOptions
        c.satelliteOverlay = GIBSTileOverlay(layer: satelliteLayer)
        c.satelliteLayerName = satelliteLayer
        c.lastShowRain = showRain
        c.lastShowSatellite = showSatellite
        if showSatellite, let overlay = c.satelliteOverlay { map.addOverlay(overlay, level: .aboveRoads) }
        if showRain, let overlay = c.rainOverlay { map.addOverlay(overlay, level: .aboveRoads) }
        applyRegion(to: map, context: context)
        return map
    }

    func updateNSView(_ map: MKMapView, context: Context) {
        let c = context.coordinator
        let center = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        c.annotation.coordinate = center

        if c.rainPath != frame?.path || c.rainHost != host || c.rainOptions != tileOptions {
            if let old = c.rainOverlay { map.removeOverlay(old) }
            let overlay = RadarTileOverlay(host: host, path: frame?.path ?? "", options: tileOptions)
            c.rainOverlay = overlay
            c.rainPath = frame?.path
            c.rainHost = host
            c.rainOptions = tileOptions
            if showRain { map.addOverlay(overlay, level: .aboveRoads) }
        }

        if c.satelliteLayerName != satelliteLayer {
            if let old = c.satelliteOverlay { map.removeOverlay(old) }
            let overlay = GIBSTileOverlay(layer: satelliteLayer)
            c.satelliteOverlay = overlay
            c.satelliteLayerName = satelliteLayer
            if showSatellite { map.addOverlay(overlay, level: .aboveRoads) }
            if showRain, let rain = c.rainOverlay {
                map.removeOverlay(rain)
                map.addOverlay(rain, level: .aboveRoads)
            }
        }

        if c.lastShowRain != showRain {
            if showRain, let overlay = c.rainOverlay { map.addOverlay(overlay, level: .aboveRoads) }
            else if let overlay = c.rainOverlay { map.removeOverlay(overlay) }
            c.lastShowRain = showRain
        }
        if c.lastShowSatellite != showSatellite {
            if showSatellite, let overlay = c.satelliteOverlay { map.addOverlay(overlay, level: .aboveRoads) }
            else if let overlay = c.satelliteOverlay { map.removeOverlay(overlay) }
            c.lastShowSatellite = showSatellite
            if showSatellite, showRain, let rain = c.rainOverlay {
                map.removeOverlay(rain)
                map.addOverlay(rain, level: .aboveRoads)
            }
        }

        applyRegion(to: map, context: context)
    }

    private func applyRegion(to map: MKMapView, context: Context) {
        let region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
            span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)
        )
        let c = context.coordinator
        if let current = c.requestedRegion,
           abs(current.center.latitude - region.center.latitude) < 0.0001,
           abs(current.center.longitude - region.center.longitude) < 0.0001,
           abs(current.span.latitudeDelta - region.span.latitudeDelta) < 0.01 {
            return
        }
        c.requestedRegion = region
        map.setRegion(region, animated: false)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, MKMapViewDelegate {
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if overlay is MKTileOverlay {
                return MKTileOverlayRenderer(overlay: overlay)
            }
            return MKOverlayRenderer(overlay: overlay)
        }

        let annotation = MKPointAnnotation()
        var rainOverlay: RadarTileOverlay?
        var rainPath: String?
        var rainHost: String?
        var rainOptions: String?
        var satelliteOverlay: GIBSTileOverlay?
        var satelliteLayerName: String?
        var lastShowRain = true
        var lastShowSatellite = false
        var requestedRegion: MKCoordinateRegion?
    }
}

private final class RadarTileOverlay: MKTileOverlay {
    let host: String
    let path: String
    let options: String

    init(host: String, path: String, options: String = "1_1") {
        self.host = host
        self.path = path
        self.options = options
        super.init(urlTemplate: nil)
        tileSize = CGSize(width: 256, height: 256)
        minimumZ = 0
        maximumZ = 12
        canReplaceMapContent = false
    }


    override func loadTile(at path: MKTileOverlayPath, result: @escaping (Data?, Error?) -> Void) {

        let shift = max(0, path.z - 7)
        let z = path.z - shift
        let x = path.x >> shift
        let y = path.y >> shift
        guard let url = URL(string: "\(host)\(self.path)/256/\(z)/\(x)/\(y)/2/\(options).png") else {
            result(nil, URLError(.badURL))
            return
        }
        URLSession.shared.dataTask(with: url) { data, _, error in
            guard let data, error == nil else {
                result(nil, error)
                return
            }
            if shift == 0 {
                result(data, nil)
            } else {
                result(GIBSTileOverlay.croppedPNG(data, path: path, shift: shift), nil)
            }
        }.resume()
    }
}

private final class GIBSTileOverlay: MKTileOverlay {
    let layer: String
    let matrixSet: String
    let maxNativeZ: Int

    init(layer: String) {
        self.layer = layer
        if layer.contains("Band13") {
            matrixSet = "GoogleMapsCompatible_Level6"
            maxNativeZ = 6
        } else {
            matrixSet = "GoogleMapsCompatible_Level7"
            maxNativeZ = 7
        }
        super.init(urlTemplate: nil)
        tileSize = CGSize(width: 256, height: 256)
        minimumZ = 0
        maximumZ = 12
        canReplaceMapContent = false
    }


    override func loadTile(at path: MKTileOverlayPath, result: @escaping (Data?, Error?) -> Void) {
        let shift = max(0, path.z - maxNativeZ)
        let z = path.z - shift
        let x = path.x >> shift
        let y = path.y >> shift
        guard let url = URL(string: "https://gibs.earthdata.nasa.gov/wmts/epsg3857/best/\(layer)/default/\(matrixSet)/\(z)/\(y)/\(x).png") else {
            result(nil, URLError(.badURL))
            return
        }
        URLSession.shared.dataTask(with: url) { data, _, error in
            guard let data, error == nil else {
                result(nil, error)
                return
            }
            if shift == 0 {
                result(data, nil)
            } else {
                result(Self.croppedPNG(data, path: path, shift: shift), nil)
            }
        }.resume()
    }

    static func croppedPNG(_ data: Data, path: MKTileOverlayPath, shift: Int) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        let cells = 1 << shift
        let cell = image.width / cells
        guard cell > 0 else { return nil }
        let subX = (path.x % cells) * cell
        let subY = (path.y % cells) * cell
        guard let cropped = image.cropping(to: CGRect(x: subX, y: subY, width: cell, height: cell)) else { return nil }
        let out = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(out, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, cropped, nil)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return out as Data
    }
}


