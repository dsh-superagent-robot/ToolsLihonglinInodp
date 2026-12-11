// Architecture: PortsAndAdapters
// Layer: Presentation / system adapter
import Foundation
import StoreKit
import SwiftUI

@MainActor
final class SubscriptionTLIManager: ObservableObject {
    static let weeklyProductID = "com.level.floor.cairn.week.hong"
    static let yearlyProductID = "com.level.floor.cairn.year.hong"
    static let productIDs = [weeklyProductID, yearlyProductID]

    @Published private(set) var availableTLIProducts: [Product] = []
    @Published private(set) var membershipTLIActive = false
    @Published private(set) var membershipTLIExpiration: Date?
    @Published private(set) var loadingTLIProducts = false
    @Published private(set) var purchasingTLIValue = false
    @Published var subscriptionTLIError: String?

    var weeklyTLIProduct: Product? {
        availableTLIProducts.first { $0.id == Self.weeklyProductID }
    }

    var yearlyTLIProduct: Product? {
        availableTLIProducts.first { $0.id == Self.yearlyProductID }
    }

    func loadTLIProducts() async {
        guard availableTLIProducts.isEmpty, !loadingTLIProducts else { return }
        loadingTLIProducts = true
        defer { loadingTLIProducts = false }
        do {
            availableTLIProducts = try await Product.products(for: Self.productIDs)
                .sorted { $0.price < $1.price }
        } catch {
            subscriptionTLIError = "无法加载订阅商品，请检查网络后重试。"
        }
    }

    func refreshTLIMembership() async {
        var active = false
        var expiration: Date?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            guard Self.productIDs.contains(transaction.productID), transaction.revocationDate == nil else { continue }
            if let date = transaction.expirationDate {
                if date > Date() {
                    active = true
                    expiration = date
                }
            } else {
                active = true
            }
        }
        membershipTLIActive = active
        membershipTLIExpiration = expiration
    }

    func purchaseTLI(_ product: Product) async {
        guard !purchasingTLIValue else { return }
        purchasingTLIValue = true
        subscriptionTLIError = nil
        defer { purchasingTLIValue = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    await refreshTLIMembership()
                case .unverified:
                    subscriptionTLIError = "购买校验失败，请稍后重试。"
                }
            case .userCancelled:
                break
            case .pending:
                subscriptionTLIError = "购买正在等待批准。"
            @unknown default:
                subscriptionTLIError = "购买未完成，请稍后重试。"
            }
        } catch {
            subscriptionTLIError = "购买未完成：\(error.localizedDescription)"
        }
    }

    func restoreTLIPurchases() async {
        subscriptionTLIError = nil
        do {
            try await AppStore.sync()
            await refreshTLIMembership()
            if !membershipTLIActive {
                subscriptionTLIError = "未找到可恢复的订阅。"
            }
        } catch {
            subscriptionTLIError = "恢复购买失败：\(error.localizedDescription)"
        }
    }
}
