import Foundation

public enum PlaylistFilter {
    public static let extensions: Set<String> = ["mp3", "m4a", "aac", "wav", "aiff", "aif", "flac", "caf"]

    /// Solo i file audio leggibili, senza file nascosti, in ordine alfabetico.
    public static func audioFiles(_ urls: [URL]) -> [URL] {
        urls
            .filter { !$0.lastPathComponent.hasPrefix(".") && extensions.contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent.lowercased() < $1.lastPathComponent.lowercased() }
    }

    /// Titolo leggibile dal nome del file: "03 - Late Night Session.mp3" → "Late Night Session".
    public static func title(for url: URL) -> String {
        var name = url.deletingPathExtension().lastPathComponent
        if let range = name.range(of: #"^\d+\s*[-_.]\s*"#, options: .regularExpression) {
            name.removeSubrange(range)
        }
        return name.replacingOccurrences(of: "_", with: " ")
    }
}
