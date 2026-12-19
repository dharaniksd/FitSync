import Foundation

@MainActor
class RenphoHealthManager: NSObject, ObservableObject {
    @Published var isConnected = false
    @Published var lastSyncDate: Date?
    @Published var syncError: String?
    @Published var weightHistory: [RenphoWeight] = []
    
    private let session = URLSession.shared
    private var apiToken: String?
    private var userId: String?
    
    static let shared = RenphoHealthManager()
    
    func connect(userId: String, apiKey: String) {
        self.userId = userId
        self.apiToken = apiKey
        validateConnection(userId: userId)
    }
    
    private func validateConnection(userId: String) {
        guard let token = apiToken else {
            syncError = "API key not set"
            return
        }
        
        var request = URLRequest(url: URL(string: "https://api.renpho.com/users/\(userId)/profile")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 10
        
        session.dataTask(with: request) { [weak self] _, response, error in
            Task { @MainActor in
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                    self?.isConnected = true
                    self?.syncError = nil
                } else {
                    self?.syncError = error?.localizedDescription ?? "Connection failed"
                    self?.isConnected = false
                }
            }
        }.resume()
    }
    
    func fetchWeightHistory(userId: String) {
        guard isConnected, let token = apiToken else { return }
        
        var request = URLRequest(url: URL(string: "https://api.renpho.com/users/\(userId)/weights?limit=30")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 10
        
        session.dataTask(with: request) { [weak self] data, response, error in
            Task { @MainActor in
                guard let data = data else {
                    self?.syncError = error?.localizedDescription ?? "Failed to fetch data"
                    return
                }
                
                do {
                    let decoder = JSONDecoder()
                    decoder.dateDecodingStrategy = .secondsSince1970
                    let response = try decoder.decode(RenphoWeightResponse.self, from: data)
                    self?.weightHistory = response.weights.sorted { $0.timestamp > $1.timestamp }
                    self?.syncError = nil
                } catch {
                    self?.syncError = "Failed to parse weight data: \(error.localizedDescription)"
                }
            }
        }.resume()
    }
    
    func syncWeight(userId: String, weight: Double, date: Date = Date()) {
        guard isConnected, let token = apiToken else { return }
        
        let payload: [String: Any] = [
            "userId": userId,
            "weight": weight,
            "unit": "kg",
            "timestamp": Int(date.timeIntervalSince1970)
        ]
        
        var request = URLRequest(url: URL(string: "https://api.renpho.com/weights")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        } catch {
            syncError = "Failed to encode request: \(error.localizedDescription)"
            return
        }
        
        session.dataTask(with: request) { [weak self] _, response, error in
            Task { @MainActor in
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                    self?.lastSyncDate = Date()
                    self?.syncError = nil
                } else {
                    self?.syncError = error?.localizedDescription ?? "Sync failed"
                }
            }
        }.resume()
    }
}

struct RenphoWeight: Codable, Identifiable {
    let id: String
    let weight: Double
    let timestamp: Date
    let unit: String
}

struct RenphoWeightResponse: Codable {
    let weights: [RenphoWeight]
}
