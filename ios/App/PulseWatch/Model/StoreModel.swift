import Foundation
import StoreKit

/// The yearly subscription, the same rule as the phone (index.html locked()): while the product cannot be
/// loaded nothing is locked; once it is, starting a workout needs an active subscription or free trial.
@MainActor
final class StoreModel: ObservableObject {
    static let productId = "ch.mathiasmeier.pulse.yearly"

    @Published private(set) var available = false
    @Published private(set) var active = false
    @Published private(set) var trialEligible = false
    @Published private(set) var price = ""
    @Published var message: String?

    private var product: Product?
    private var updates: Task<Void, Never>?

    var locked: Bool { available && !active }

    #if DEBUG
    /// Builds installed from the Mac (Debug) are unlocked: the App Store subscription does not exist for them.
    /// Launch argument -paywall brings the paywall back for testing. Release builds do not contain this.
    private static var devUnlocked: Bool { !ProcessInfo.processInfo.arguments.contains { $0 == "-paywall" || $0 == "paywall" } }
    #endif

    init() {
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                await self?.refresh()
            }
        }
        Task { await refresh() }
    }

    func refresh() async {
        if product == nil { product = try? await Product.products(for: [Self.productId]).first }
        if let p = product {
            available = true
            price = p.displayPrice
            if let sub = p.subscription, let intro = sub.introductoryOffer, intro.paymentMode == .freeTrial {
                trialEligible = await sub.isEligibleForIntroOffer
            } else {
                trialEligible = false
            }
        }
        var on = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let t) = result, t.productID == Self.productId, t.revocationDate == nil else { continue }
            if let exp = t.expirationDate, exp < Date() { continue }
            on = true
        }
        #if DEBUG
        if Self.devUnlocked { on = true }
        #endif
        active = on
    }

    func purchase() async {
        guard let p = product else { message = L("pwErr"); return }
        do {
            switch try await p.purchase() {
            case .success(let v):
                if case .verified(let t) = v { await t.finish() }
            case .pending:
                message = L("pwPending")
            default: break
            }
        } catch {
            message = L("pwErr")
        }
        await refresh()
    }

    func restore() async {
        do { try await AppStore.sync() } catch { message = L("pwErr"); return }
        await refresh()
        if !active { message = L("restoreNone") }
    }

    #if DEBUG
    /// screenshots: show the paywall even when already subscribed (the price comes from the App Store)
    func demoLocked() { available = true; active = false; trialEligible = true }
    #endif
}
