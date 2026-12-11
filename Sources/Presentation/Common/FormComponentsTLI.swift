// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct TLIAmountField: View {
    let placeholder: String
    @Binding var amount: Decimal
    @FocusState private var focusedTLI: Bool
    @State private var textTLI = ""

    var body: some View {
        TextField(placeholder, text: $textTLI)
            .keyboardType(.decimalPad)
            .multilineTextAlignment(.trailing)
            .focused($focusedTLI)
            .onAppear {
                if textTLI.isEmpty { textTLI = amount == 0 ? "" : amount.tliString }
            }
            .onChange(of: focusedTLI) { newValue in
                if newValue {
                    textTLI = amount == 0 ? "" : amount.tliString
                } else {
                    commitTLI()
                }
            }
            .onChange(of: textTLI) { newValue in
                if let parsed = Decimal.tliParse(newValue) { amount = parsed }
            }
            .onChange(of: amount) { newValue in
                guard !focusedTLI else { return }
                if let parsed = Decimal.tliParse(textTLI), parsed == newValue { return }
                textTLI = newValue == 0 ? "" : newValue.tliString
            }
    }

    private func commitTLI() {
        guard let parsed = Decimal.tliParse(textTLI) else {
            textTLI = amount == 0 ? "" : amount.tliString
            return
        }
        amount = parsed
        textTLI = parsed == 0 ? "" : parsed.tliString
    }
}

struct TLIFormRow<Content: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder var content: Content

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14))
                    .foregroundStyle(TLITheme.text)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(TLITheme.secondaryText)
                }
            }
            Spacer(minLength: 8)
            content
        }
        .frame(minHeight: TLITheme.rowHeight)
        .padding(.horizontal, 14)
    }
}

struct TLIValueRow: View {
    let title: String
    var value: String = ""
    var showsChevron = true
    var valueColor: Color = TLITheme.secondaryText

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(TLITheme.text)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 14))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .truncationMode(.middle)
            if showsChevron { TLIRowChevron() }
        }
        .frame(minHeight: TLITheme.rowHeight)
        .padding(.horizontal, 14)
    }
}

struct TLIBanner: View {
    enum KindTLI { case info, warning, error, success }
    let kindTLI: KindTLI
    let textTLI: String

    private var colorTLI: Color {
        switch kindTLI {
        case .info: TLITheme.brand
        case .warning: TLITheme.iconOrange
        case .error: TLITheme.danger
        case .success: TLITheme.success
        }
    }

    private var backgroundTLI: Color {
        switch kindTLI {
        case .info: TLITheme.brand.opacity(0.08)
        case .warning: TLITheme.warningBackground
        case .error: TLITheme.danger.opacity(0.08)
        case .success: TLITheme.success.opacity(0.08)
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: kindTLI == .error ? "exclamationmark.circle" : "info.circle")
                .font(.system(size: 13))
                .foregroundStyle(colorTLI)
            Text(textTLI)
                .font(.system(size: 12))
                .foregroundStyle(colorTLI)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(backgroundTLI)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct TLIReadOnlySummaryRow: View {
    let label: String
    let value: String
    var emphasis = false
    var color: Color = TLITheme.text

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: emphasis ? 15 : 13, weight: emphasis ? .semibold : .regular))
                .foregroundStyle(emphasis ? TLITheme.text : TLITheme.secondaryText)
            Spacer()
            Text(value)
                .font(.system(size: emphasis ? 16 : 13, weight: emphasis ? .bold : .medium))
                .foregroundStyle(color)
        }
        .frame(minHeight: emphasis ? 34 : 26)
    }
}

struct TLISectionTitle: View {
    let title: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(TLITheme.secondaryText)
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(TLITheme.brand)
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 2)
    }
}
