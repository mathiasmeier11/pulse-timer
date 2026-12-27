import SwiftUI

/// Shown when Start is pressed without a subscription: the same offer as the phone's paywall.
struct PaywallView: View {
    @EnvironmentObject var store: StoreModel
    @EnvironmentObject var controller: Controller
    @State private var busy = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(L(store.trialEligible ? "pwTitle" : "pwTitleNo")).font(.headline)
                Text(L(store.trialEligible ? "stNoneTrial" : "stNoneS", ["p": store.price]))
                    .font(.footnote.weight(.semibold)).foregroundStyle(Theme.action)
                ForEach(["pwB1", "pwB2", "pwB3"], id: \.self) { k in
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "checkmark").font(.caption2.weight(.bold)).foregroundStyle(Theme.rest)
                        Text(L(k)).font(.caption2)
                    }
                }
                Button {
                    busy = true
                    Task { await store.purchase(); busy = false; if store.active { controller.paywall = false } }
                } label: {
                    Text(L(store.trialEligible ? "pwBtnTrial" : "pwBtnSub", ["p": store.price]))
                        .multilineTextAlignment(.center).padding(.horizontal, 8).padding(.vertical, 6)
                }
                .buttonStyle(ActionButtonStyle())
                .disabled(busy)
                if let m = store.message { Text(m).font(.caption2).foregroundStyle(Theme.prep) }
                Text(L(store.trialEligible ? "pwFine" : "pwFineNo", ["p": store.price]))
                    .font(.system(size: 10)).foregroundStyle(Theme.muted)
                Button {
                    busy = true
                    Task { await store.restore(); busy = false; if store.active { controller.paywall = false } }
                } label: { Text(L("restore")).font(.footnote).frame(maxWidth: .infinity) }
                .disabled(busy)
                Link(L("terms"), destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                    .font(.caption2).foregroundStyle(Theme.muted)
                Link(L("privacy"), destination: URL(string: "https://mathiasmeier11.github.io/pulse-timer/privacy.html")!)
                    .font(.caption2).foregroundStyle(Theme.muted)
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L("later")) { controller.paywall = false }
                    .foregroundStyle(Theme.onAction)   // dark on the pale tint
            }
        }
        .onAppear { store.message = nil }
    }
}
