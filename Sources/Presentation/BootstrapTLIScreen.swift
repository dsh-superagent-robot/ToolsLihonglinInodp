// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct BootstrapTLIScreen: View {
    @StateObject private var modelTLI = BootstrapTLIModel()

    var body: some View {
        Group {
            if let store = modelTLI.activeTLIStore {
                EntryTLIWorkspace()
                    .environmentObject(store)
            } else if let error = modelTLI.bootstrapTLIError {
                VStack(spacing: 14) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 34))
                        .foregroundStyle(TLITheme.warning)
                    Text("无法读取本地数据")
                        .font(.system(size: 18, weight: .semibold))
                    Text(error)
                        .font(.system(size: 13))
                        .foregroundStyle(TLITheme.secondaryText)
                        .multilineTextAlignment(.center)
                    Button("重试") {
                        modelTLI.bootstrapTLIError = nil
                        Task { await modelTLI.startTLI() }
                    }
                    .buttonStyle(TLIPrimaryButtonStyle())
                    .padding(.horizontal, 60)
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(TLITheme.background)
            } else {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("正在准备")
                        .font(.system(size: 14))
                        .foregroundStyle(TLITheme.secondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(TLITheme.background)
            }
        }
        .task { await modelTLI.startTLI() }
    }
}
