// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import UIKit

struct MainTabTLIView: View {
    @State private var selectedTLITab = 0

    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor.white
        appearance.shadowColor = UIColor(white: 0.9, alpha: 1)
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some View {
        TabView(selection: $selectedTLITab) {
            NavigationStack {
                InvoicesTLIListScreen(kindTLI: .invoice)
                    .toolbarBackground(.visible, for: .tabBar)
                    .toolbarBackground(Color.white, for: .tabBar)
            }
            .tabItem {
                Label("发票", systemImage: "doc.text")
            }
            .tag(0)

            NavigationStack {
                InvoicesTLIListScreen(kindTLI: .estimate)
                    .toolbarBackground(.visible, for: .tabBar)
                    .toolbarBackground(Color.white, for: .tabBar)
            }
            .tabItem {
                Label("估价", systemImage: "doc.plaintext")
            }
            .tag(1)

            NavigationStack {
                ClientsTLIListScreen()
                    .toolbarBackground(.visible, for: .tabBar)
                    .toolbarBackground(Color.white, for: .tabBar)
            }
            .tabItem {
                Label("客户", systemImage: "person.2")
            }
            .tag(2)

            NavigationStack {
                ItemsTLIListScreen()
                    .toolbarBackground(.visible, for: .tabBar)
                    .toolbarBackground(Color.white, for: .tabBar)
            }
            .tabItem {
                Label("商品", systemImage: "square.grid.2x2")
            }
            .tag(3)

            NavigationStack {
                MoreTLIScreen()
                    .toolbarBackground(.visible, for: .tabBar)
                    .toolbarBackground(Color.white, for: .tabBar)
            }
            .tabItem {
                Label("更多", systemImage: "ellipsis.circle")
            }
            .tag(4)
        }
        .tint(TLITheme.brand)
    }
}
