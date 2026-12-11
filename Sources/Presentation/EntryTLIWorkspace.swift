// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct EntryTLIWorkspace: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @StateObject private var subscriptionTLI = SubscriptionTLIManager()

    var body: some View {
        Group {
            if workspaceTLI.activeTLISettings.onboardingCompleted {
                MainTabTLIView()
            } else {
                OnboardingTLIScreen()
            }
        }
        .environmentObject(subscriptionTLI)
        .task {
            await subscriptionTLI.refreshTLIMembership()
            await subscriptionTLI.loadTLIProducts()
            _ = await workspaceTLI.applyTLISilently(.generateTLIRecurringDue(now: Date()))
        }
        .overlay(alignment: .top) {
            if let notice = workspaceTLI.noticeTLIMessage {
                Text(notice)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(TLITheme.success))
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .alert("操作失败", isPresented: Binding(
            get: { workspaceTLI.errorTLIMessage != nil },
            set: { if !$0 { workspaceTLI.clearTLIError() } }
        )) {
            Button("知道了", role: .cancel) { workspaceTLI.clearTLIError() }
        } message: {
            Text(workspaceTLI.errorTLIMessage ?? "")
        }
    }
}
