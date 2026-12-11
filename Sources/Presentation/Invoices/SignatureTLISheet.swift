// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import UIKit

struct SignatureTLISheet: View {
    @Environment(\.dismiss) private var dismissTLI
    let onSaveTLI: (Data) -> Void

    @State private var finishedTLIStrokes: [[CGPoint]] = []
    @State private var activeTLIStroke: [CGPoint] = []
    @State private var canvasTLISize: CGSize = .zero
    @State private var errorTLIMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Text("请在下方区域签名")
                    .font(.system(size: 12))
                    .foregroundStyle(TLITheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)

                GeometryReader { proxy in
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.white)
                        signatureTLIPath(in: proxy.size)
                            .stroke(Color.black, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        if finishedTLIStrokes.isEmpty, activeTLIStroke.isEmpty {
                            Text("在此签名")
                                .font(.system(size: 15))
                                .foregroundStyle(TLITheme.placeholderText)
                        }
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(TLITheme.rowSeparator, lineWidth: 1)
                    )
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                if activeTLIStroke.isEmpty || distanceTLI(activeTLIStroke.last!, value.location) >= 5 {
                                    activeTLIStroke.append(value.location)
                                }
                            }
                            .onEnded { _ in
                                if !activeTLIStroke.isEmpty {
                                    finishedTLIStrokes.append(activeTLIStroke)
                                    activeTLIStroke = []
                                }
                            }
                    )
                    .onAppear { canvasTLISize = proxy.size }
                }
                .frame(height: 240)
                .padding(.horizontal, 16)

                HStack(spacing: 16) {
                    Button("清除") {
                        finishedTLIStrokes = []
                        activeTLIStroke = []
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(TLITheme.secondaryText)

                    Spacer()

                    Text("签署日期将记录为今天")
                        .font(.system(size: 11))
                        .foregroundStyle(TLITheme.placeholderText)
                }
                .padding(.horizontal, 16)

                if let errorTLIMessage {
                    Text(errorTLIMessage)
                        .font(.system(size: 12))
                        .foregroundStyle(TLITheme.danger)
                }

                Spacer()
            }
            .padding(.top, 14)
            .background(TLITheme.background)
            .navigationTitle("签名")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismissTLI() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") { saveTLI() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func signatureTLIPath(in size: CGSize) -> Path {
        var path = Path()
        for stroke in finishedTLIStrokes + [activeTLIStroke] {
            guard let first = stroke.first else { continue }
            path.move(to: first)
            for point in stroke.dropFirst() {
                path.addLine(to: point)
            }
        }
        return path
    }

    private func distanceTLI(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2))
    }

    private func saveTLI() {
        guard !finishedTLIStrokes.isEmpty else {
            errorTLIMessage = "请先签名"
            return
        }
        let size = CGSize(width: 660, height: 240)
        let scale = size.width / max(canvasTLISize.width, 1)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            UIColor.clear.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor.black.setStroke()
            for stroke in finishedTLIStrokes {
                guard let first = stroke.first else { continue }
                let path = UIBezierPath()
                path.lineWidth = 2
                path.lineCapStyle = .round
                path.lineJoinStyle = .round
                path.move(to: CGPoint(x: first.x * scale, y: first.y * scale))
                for point in stroke.dropFirst() {
                    path.addLine(to: CGPoint(x: point.x * scale, y: point.y * scale))
                }
                path.stroke()
            }
        }
        guard let data = image.pngData() else {
            errorTLIMessage = "签名保存失败"
            return
        }
        onSaveTLI(data)
        dismissTLI()
    }
}
