import SwiftUI
import MapKit

struct RadarView: View {
    @State private var maps: RadarMaps?
    @State private var frameIndex = 0
    @State private var isPlaying = false
    @State private var loadFailed = false
    @State private var playTask: Task<Void, Never>?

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

            if let maps, !maps.frames.isEmpty {
                RadarMapView(host: maps.host, frame: maps.frames[min(frameIndex, maps.frames.count - 1)],
                             latitude: WeatherData.shared.latitude, longitude: WeatherData.shared.longitude)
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
        let frame = maps.frames[min(frameIndex, maps.frames.count - 1)]
        return Date(timeIntervalSince1970: TimeInterval(frame.time)).formatted(date: .omitted, time: .shortened)
    }

    private func load() async {
        do { maps = try await WeatherAPI.radarMaps(); frameIndex = max((maps?.frames.count ?? 1) - 1, 0) }
        catch { maps = nil; loadFailed = true }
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
    var frame: RadarFrame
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
        map.setRegion(MKCoordinateRegion(center: center, span: MKCoordinateSpan(latitudeDelta: 7, longitudeDelta: 7)), animated: false)
        let annotation = MKPointAnnotation()
        annotation.coordinate = center
        map.addAnnotation(annotation)
        context.coordinator.overlay.host = host
        context.coordinator.overlay.path = frame.path
        map.addOverlay(context.coordinator.overlay, level: .aboveRoads)
        return map
    }

    func updateNSView(_ map: MKMapView, context: Context) {
        context.coordinator.overlay.path = frame.path
        map.removeOverlays(map.overlays.filter { $0 is MKTileOverlay })
        map.addOverlay(context.coordinator.overlay, level: .aboveRoads)
        let center = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        if map.centerCoordinate.latitude != latitude || map.centerCoordinate.longitude != longitude {
            map.setRegion(MKCoordinateRegion(center: center, span: map.region.span), animated: false)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        let overlay = RadarTileOverlay()
    }
}

private final class RadarTileOverlay: MKTileOverlay {
    var host = "https://tilecache.rainviewer.com"
    var path = ""

    override init(urlTemplate: String? = nil) {
        super.init(urlTemplate: nil)
        tileSize = CGSize(width: 256, height: 256)
        minimumZ = 0
        maximumZ = 12
        canReplaceMapContent = false
    }

    override func url(forTilePath tile: MKTileOverlayPath) -> URL {
        URL(string: "\(host)\(path)/256/\(tile.z)/\(tile.x)/\(tile.y)/2/1_1.png")!
    }
}

