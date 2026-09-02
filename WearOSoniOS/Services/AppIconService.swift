import Foundation
import UIKit

/// Service responsible for fetching and caching app icons
/// Used to provide visual context for notifications on the watch
class AppIconService: ObservableObject {
    static let shared = AppIconService()
    
    // MARK: - Properties
    
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private let memoryCache = NSCache<NSString, UIImage>()
    
    // iTunes Search API URL
    private let lookupURL = "https://itunes.apple.com/lookup?bundleId="
    
    // Known system app icons (sf symbols mapping)
    private let systemAppIcons: [String: String] = [
        "com.apple.MobileSMS": "message.fill",
        "com.apple.mobilemail": "envelope.fill",
        "com.apple.mobilephone": "phone.fill",
        "com.apple.mobilecal": "calendar",
        "com.apple.reminders": "list.bullet",
        "com.apple.Notes": "note.text",
        "com.apple.Preferences": "gear",
        "com.apple.Music": "music.note",
        "com.apple.Photos": "photo",
        "com.apple.camera": "camera.fill",
        "com.apple.weather": "cloud.sun.fill",
        "com.apple.Maps": "map.fill",
        "com.apple.Health": "heart.fill",
        "com.apple.Wallet": "creditcard.fill"
    ]
    
    // MARK: - Initialization
    
    private init() {
        // Setup cache directory
        let paths = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)
        cacheDirectory = paths[0].appendingPathComponent("AppIcons")
        
        createCacheDirectory()
    }
    
    private func createCacheDirectory() {
        if !fileManager.fileExists(atPath: cacheDirectory.path) {
            do {
                try fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
            } catch {
                print("❌ AppIconService: Failed to create cache directory: \(error)")
            }
        }
    }
    
    // MARK: - Public API
    
    /// Fetches an app icon for the given bundle ID
    /// - Parameters:
    ///   - bundleId: The bundle identifier of the app (e.g., "com.whatsapp.WhatsApp")
    ///   - completion: Closure called with the icon data (PNG) or nil if not found
    func getIcon(for bundleId: String) async -> Data? {
        // 1. Check Memory Cache
        if let cachedImage = memoryCache.object(forKey: bundleId as NSString),
           let data = cachedImage.pngData() {
            return data
        }
        
        // 2. Check Disk Cache
        if let diskData = loadFromDisk(bundleId: bundleId) {
            // Hydrate memory cache
            if let image = UIImage(data: diskData) {
                memoryCache.setObject(image, forKey: bundleId as NSString)
            }
            return diskData
        }
        
        // 3. Check System Apps (SF Symbols)
        if let systemIconName = systemAppIcons[bundleId] {
            return await generateSystemIcon(name: systemIconName)
        }

        guard UserDefaults.standard.bool(forKey: "allowOnlineIconLookup") else {
            return nil
        }

        // 4. Fetch from Apple's public lookup service when the user opts in.
        return await fetchFromNetwork(bundleId: bundleId)
    }
    
    // MARK: - Network Fetching
    
    private func fetchFromNetwork(bundleId: String) async -> Data? {
        guard let url = URL(string: lookupURL + bundleId) else { return nil }
        
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                return nil
            }
            
            // Parse iTunes Response
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let results = json["results"] as? [[String: Any]],
                  let firstResult = results.first,
                  let artworkUrlString = firstResult["artworkUrl60"] as? String, // Prefer 60x60 for watch
                  let artworkUrl = URL(string: artworkUrlString) else {
                return nil
            }
            
            // Download Image
            let (imageData, imageResponse) = try await URLSession.shared.data(from: artworkUrl)
            
            guard let imageHttpResponse = imageResponse as? HTTPURLResponse,
                  imageHttpResponse.statusCode == 200 else {
                return nil
            }
            
            // Cache and Return
            saveToDisk(data: imageData, bundleId: bundleId)
            
            if let image = UIImage(data: imageData) {
                memoryCache.setObject(image, forKey: bundleId as NSString)
            }
            
            print("✅ AppIconService: Fetched icon for \(bundleId)")
            return imageData
            
        } catch {
            print("❌ AppIconService: Network error for \(bundleId): \(error)")
            return nil
        }
    }
    
    // MARK: - System Icon Generation
    
    @MainActor
    private func generateSystemIcon(name: String) -> Data? {
        let config = UIImage.SymbolConfiguration(pointSize: 40, weight: .medium)
        guard let image = UIImage(systemName: name, withConfiguration: config)?.withTintColor(.white, renderingMode: .alwaysOriginal) else {
            return nil
        }
        
        // Render on a colored background (iOS style)
        let size = CGSize(width: 60, height: 60)
        let renderer = UIGraphicsImageRenderer(size: size)
        
        let finalImage = renderer.image { ctx in
            // Background
            let rect = CGRect(origin: .zero, size: size)
            UIBezierPath(roundedRect: rect, cornerRadius: 12).addClip()
            UIColor.systemGray.setFill()
            ctx.fill(rect)
            
            // Symbol
            let symbolSize = image.size
            let x = (size.width - symbolSize.width) / 2
            let y = (size.height - symbolSize.height) / 2
            image.draw(at: CGPoint(x: x, y: y))
        }
        
        return finalImage.pngData()
    }
    
    // MARK: - Disk Cache Helpers
    
    private func loadFromDisk(bundleId: String) -> Data? {
        let fileUrl = cacheDirectory.appendingPathComponent(bundleId).appendingPathExtension("png")
        return try? Data(contentsOf: fileUrl)
    }
    
    private func saveToDisk(data: Data, bundleId: String) {
        let fileUrl = cacheDirectory.appendingPathComponent(bundleId).appendingPathExtension("png")
        do {
            try data.write(to: fileUrl)
        } catch {
            print("❌ AppIconService: Failed to write to disk: \(error)")
        }
    }
    
    func clearCache() {
        memoryCache.removeAllObjects()
        try? fileManager.removeItem(at: cacheDirectory)
        createCacheDirectory()
    }
}
