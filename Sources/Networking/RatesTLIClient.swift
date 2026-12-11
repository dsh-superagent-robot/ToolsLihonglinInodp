// Architecture: PortsAndAdapters
// Layer: Network
import Foundation

struct CurrencyTLIRecord: Codable, Equatable, Sendable {
    let iso_code: String
    let name: String
    let symbol: String?
}

struct RateTLIRecord: Codable, Equatable, Sendable {
    let date: String
    let base: String
    let quote: String
    let rate: Double
}

struct RatesTLIClient: Sendable {
    let baseURLTLI: URL
    let sessionTLI: URLSession

    init(baseURLTLI: URL = TLIAppEnvironment.ratesBaseURL, sessionTLI: URLSession = .shared) {
        self.baseURLTLI = baseURLTLI
        self.sessionTLI = sessionTLI
    }

    func fetchTLICurrencies() async throws -> [CurrencyTLIRecord] {
        var components = URLComponents(url: baseURLTLI.appendingPathComponent("v2/currencies"), resolvingAgainstBaseURL: false)
        components?.queryItems = []
        guard let url = components?.url else { throw URLError(.badURL) }
        return try await requestTLI(url: url, as: [CurrencyTLIRecord].self)
    }

    func fetchTLIRates() async throws -> [RateTLIRecord] {
        var components = URLComponents(url: baseURLTLI.appendingPathComponent("v2/rates"), resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "base", value: "USD")]
        guard let url = components?.url else { throw URLError(.badURL) }
        return try await requestTLI(url: url, as: [RateTLIRecord].self)
    }

    private func requestTLI<T: Decodable>(url: URL, as type: T.Type) async throws -> T {
        let data = try await RemoteTLIRecords(sessionTLI: sessionTLI).fetchTLIData(fromTLI: url)
        return try JSONDecoder().decode(T.self, from: data)
    }
}

@MainActor
final class RatesTLIStore: ObservableObject {
    @Published private(set) var currencyTLIList: [CurrencyTLIRecord] = []
    @Published private(set) var rateTLIList: [RateTLIRecord] = []
    @Published private(set) var loadingTLIValue = false
    @Published var ratesTLIError: String?

    private let clientTLI = RatesTLIClient()

    var ratesByCodeTLI: [String: RateTLIRecord] {
        var result: [String: RateTLIRecord] = [:]
        for record in rateTLIList {
            guard record.base == "USD", !record.quote.isEmpty,
                  record.rate.isFinite, record.rate > 0 else { continue }
            if let existing = result[record.quote], existing.date > record.date { continue }
            result[record.quote] = record
        }
        result["USD"] = RateTLIRecord(date: result["USD"]?.date ?? "", base: "USD", quote: "USD", rate: 1)
        return result
    }

    var availableTLICodes: [String] {
        ratesByCodeTLI.keys.sorted()
    }

    var currencyNamesTLI: [String: CurrencyTLIRecord] {
        Dictionary(uniqueKeysWithValues: currencyTLIList.map { ($0.iso_code, $0) })
    }

    func loadTLIRates() async {
        guard !loadingTLIValue else { return }
        loadingTLIValue = true
        ratesTLIError = nil
        defer { loadingTLIValue = false }
        do {
            async let currencies = clientTLI.fetchTLICurrencies()
            async let rates = clientTLI.fetchTLIRates()
            let (loadedCurrencies, loadedRates) = try await (currencies, rates)
            currencyTLIList = loadedCurrencies
            rateTLIList = loadedRates.filter { $0.rate.isFinite && $0.rate > 0 }
            if rateTLIList.isEmpty {
                ratesTLIError = "暂无可用汇率"
            }
        } catch {
            ratesTLIError = "无法获取汇率，请稍后重试。"
        }
    }

    func crossTLIRate(fromTLI source: String, toTLI target: String) -> (rate: Decimal, date: String)? {
        if source == target {
            return (1, rateTLIList.first?.date ?? "")
        }
        let rates = ratesByCodeTLI
        guard let sourceRate = rates[source], let targetRate = rates[target],
              sourceRate.rate > 0, targetRate.rate > 0 else { return nil }
        let cross = Decimal(targetRate.rate) / Decimal(sourceRate.rate)
        guard cross > 0 else { return nil }
        let date = [sourceRate.date, targetRate.date].filter { !$0.isEmpty }.joined(separator: " / ")
        return (cross, date)
    }

    func displayTLIName(_ code: String) -> String {
        let symbol = currencyNamesTLI[code]?.symbol ?? ""
        return symbol.isEmpty ? code : "\(code) · \(symbol)"
    }
}
