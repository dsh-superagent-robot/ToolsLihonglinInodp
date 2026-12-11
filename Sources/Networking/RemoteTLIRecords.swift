// Architecture: PortsAndAdapters
// Layer: Network
import Foundation

struct RemoteTLIRecords: Sendable {
    let sessionTLI: URLSession

    init(sessionTLI: URLSession = .shared) {
        self.sessionTLI = sessionTLI
    }

    func fetchTLIData(fromTLI url: URL, maximumTLIBytes: Int = 2 * 1_024 * 1_024) async throws -> Data {
        guard let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http" else {
            throw URLError(.unsupportedURL)
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await sessionTLI.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        guard data.count <= maximumTLIBytes else {
            throw URLError(.dataLengthExceedsMaximum)
        }
        return data
    }
}
