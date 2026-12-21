import UIKit
import StoreKit
import Capacitor

/// The yearly subscription (StoreKit 2): one auto-renewable product with a free-trial introductory offer,
/// both configured in App Store Connect (and in Pulse.storekit for local testing from Xcode).
///
/// JS API (all return the same state object, see `state()`):
///   info()      product + current entitlement
///   purchase()  buys the subscription (starts the free trial when the user is eligible)
///   restore()   AppStore.sync(), for "Restore purchases"
///   manage()    opens the system "Manage subscription" sheet
@objc(PulseStorePlugin)
public class PulseStorePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "PulseStorePlugin"
    public let jsName = "PulseStore"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "info", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "purchase", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "restore", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "manage", returnType: CAPPluginReturnPromise)
    ]

    static let productId = "ch.mathiasmeier.pulse.yearly"
    private var product: Product?
    private var updates: Task<Void, Never>?

    override public func load() {
        // renewals, refunds, purchases made outside the app (Ask to Buy, offer codes...)
        updates = Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                if let self = self { let s = await self.state(); self.notifyListeners("change", data: s) }
            }
        }
    }

    deinit { updates?.cancel() }

    private func loadProduct() async -> Product? {
        if let p = product { return p }
        product = try? await Product.products(for: [Self.productId]).first
        return product
    }

    #if DEBUG
    /// Builds installed from the Mac (Debug) are unlocked: the App Store subscription does not exist for them.
    /// Launch argument -paywall brings the paywall back for testing. Release builds do not contain this.
    private static var devUnlocked: Bool { !ProcessInfo.processInfo.arguments.contains { $0 == "-paywall" } }
    #endif

    /// { available, price, period, trialEligible, trialDays, active, inTrial, willRenew, expires (ms) }
    private func state() async -> [String: Any] {
        var out: [String: Any] = ["available": false, "active": false, "inTrial": false, "willRenew": false, "trialEligible": false]
        if let p = await loadProduct() {
            out["available"] = true
            out["price"] = p.displayPrice
            if let sub = p.subscription {
                out["period"] = sub.subscriptionPeriod.unit == .year ? "year" : "\(sub.subscriptionPeriod.value)-\(sub.subscriptionPeriod.unit)"
                if let intro = sub.introductoryOffer, intro.paymentMode == .freeTrial {
                    let v = intro.period.value
                    switch intro.period.unit {
                    case .day: out["trialDays"] = v
                    case .week: out["trialDays"] = v * 7
                    case .month: out["trialMonths"] = v
                    case .year: out["trialMonths"] = v * 12
                    @unknown default: break
                    }
                    out["trialEligible"] = await sub.isEligibleForIntroOffer
                }
                if let status = try? await sub.status.first, case .verified(let info) = status.renewalInfo {
                    out["willRenew"] = info.willAutoRenew
                }
            }
        }
        for await result in Transaction.currentEntitlements {
            guard case .verified(let t) = result, t.productID == Self.productId, t.revocationDate == nil else { continue }
            if let exp = t.expirationDate, exp < Date() { continue }
            out["active"] = true
            out["inTrial"] = t.offerType == .introductory
            if let exp = t.expirationDate { out["expires"] = exp.timeIntervalSince1970 * 1000 }
        }
        #if DEBUG
        if Self.devUnlocked { out["active"] = true }
        #endif
        return out
    }

    @objc func info(_ call: CAPPluginCall) {
        Task { call.resolve(await state()) }
    }

    @objc func purchase(_ call: CAPPluginCall) {
        Task {
            guard let p = await loadProduct() else { call.reject("unavailable"); return }
            do {
                switch try await p.purchase() {
                case .success(let result):
                    if case .verified(let t) = result { await t.finish() }
                    var s = await state(); s["result"] = "purchased"; call.resolve(s)
                case .userCancelled:
                    var s = await state(); s["result"] = "cancelled"; call.resolve(s)
                case .pending:
                    var s = await state(); s["result"] = "pending"; call.resolve(s)
                @unknown default:
                    call.resolve(await state())
                }
            } catch {
                call.reject(error.localizedDescription)
            }
        }
    }

    @objc func restore(_ call: CAPPluginCall) {
        Task {
            do { try await AppStore.sync() } catch {
                call.reject(error.localizedDescription); return
            }
            call.resolve(await state())
        }
    }

    @objc func manage(_ call: CAPPluginCall) {
        Task { @MainActor in
            if let scene = self.bridge?.viewController?.view.window?.windowScene {
                try? await AppStore.showManageSubscriptions(in: scene)
            }
            call.resolve(await self.state())
        }
    }
}
