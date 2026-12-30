import SwiftUI

// MARK: - Thư viện Skin Đảo
//
// Skin vẽ hoàn toàn bằng SwiftUI (họa tiết tự sinh, không dùng ảnh của app khác).
// Phạm vi áp dụng trong giới hạn Live Activity chính thống:
// - Đảo mở rộng: nền tấm dưới + cụm trái/phải camera + viền keyline theo skin.
// - Đảo thu gọn: nền nhỏ sau icon và sau chỉ số hai bên camera, viền keyline.
//   Phần thân đen ở giữa đảo thu gọn là của hệ thống, app không đổi được.
// - Màn hình khóa: nền Live Activity theo skin (máy không có Dynamic Island
//   như iPhone 13 mini xem skin ở đây và ở preview trong app).
// Đây không phải skin hệ thống toàn máy kiểu app dùng exploit sửa file hệ thống.

enum IslandSkin: String, Codable, CaseIterable, Hashable {
    case none = "Mặc định"
    case blackHole = "Hố Đen"
    case lightning = "Sét Nứt"
    case violetGlow = "Tím Neon"
    case magentaDots = "Chấm Magenta"
    case codeRain = "Mưa Code"
    case gradientRing = "Viền Gradient"

    var tagline: String {
        switch self {
        case .none: return "Nền kính như hiện tại"
        case .blackHole: return "Vòng xoáy sao đen trắng"
        case .lightning: return "Tia sét trắng nứt trên nền đen"
        case .violetGlow: return "Ánh tím phát sáng từ đáy"
        case .magentaDots: return "Chấm hồng tím dạng sóng"
        case .codeRain: return "Dòng mã xanh lá cổ điển"
        case .gradientRing: return "Viền chuyển màu cam hồng"
        }
    }

    var accentColor: Color {
        switch self {
        case .none: return .cyan
        case .blackHole: return .white
        case .lightning: return .white
        case .violetGlow: return Color(hex: "A855F7")
        case .magentaDots: return Color(hex: "E879F9")
        case .codeRain: return Color(hex: "22C55E")
        case .gradientRing: return Color(hex: "F43F5E")
        }
    }
}

extension MyIslandAttributes.ContentState {
    var activeSkin: IslandSkin { skin ?? .none }
}

// MARK: - Nền skin

struct IslandSkinBackground: View {
    let skin: IslandSkin
    var cornerRadius: CGFloat = 18

    var body: some View {
        GeometryReader { geo in
            ZStack {
                base
                pattern(size: geo.size)
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(borderGradient, lineWidth: skin == .gradientRing ? 2.2 : 1.2)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    @ViewBuilder
    private var base: some View {
        switch skin {
        case .violetGlow:
            LinearGradient(
                colors: [Color.black, Color(hex: "2E1065")],
                startPoint: .top, endPoint: .bottom
            )
        case .magentaDots:
            LinearGradient(
                colors: [Color.black, Color(hex: "3B0764")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        default:
            Color.black
        }
    }

    private var borderGradient: LinearGradient {
        switch skin {
        case .gradientRing:
            return LinearGradient(
                colors: [Color.orange, Color.pink, Color.purple, Color.orange],
                startPoint: .leading, endPoint: .trailing
            )
        case .blackHole:
            return LinearGradient(
                colors: [Color.white.opacity(0.9), Color.white.opacity(0.25), Color.white.opacity(0.7)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .violetGlow:
            return LinearGradient(
                colors: [Color(hex: "A855F7"), Color(hex: "EC4899")],
                startPoint: .leading, endPoint: .trailing
            )
        case .magentaDots:
            return LinearGradient(
                colors: [Color(hex: "E879F9").opacity(0.9), Color(hex: "7C3AED").opacity(0.6)],
                startPoint: .leading, endPoint: .trailing
            )
        case .codeRain:
            return LinearGradient(
                colors: [Color(hex: "22C55E").opacity(0.9), Color(hex: "14532D")],
                startPoint: .leading, endPoint: .trailing
            )
        default:
            return LinearGradient(
                colors: [Color.white.opacity(0.65), Color.white.opacity(0.2)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }

    @ViewBuilder
    private func pattern(size: CGSize) -> some View {
        switch skin {
        case .none:
            EmptyView()
        case .blackHole:
            blackHolePattern(size: size)
        case .lightning:
            lightningPattern(size: size)
        case .violetGlow:
            violetPattern(size: size)
        case .magentaDots:
            dotsPattern(size: size)
        case .codeRain:
            codePattern(size: size)
        case .gradientRing:
            stars(count: 36, size: size, color: .white)
        }
    }

    // Số giả ngẫu nhiên cố định theo chỉ số, để họa tiết không nhảy mỗi lần vẽ lại.
    private func seeded(_ index: Int) -> Double {
        let value = sin(Double(index) * 127.1 + 311.7) * 43758.5453
        return value - floor(value)
    }

    private func stars(count: Int, size: CGSize, color: Color) -> some View {
        ZStack {
            ForEach(0..<count, id: \.self) { i in
                Circle()
                    .fill(color.opacity(0.35 + seeded(i + 500) * 0.65))
                    .frame(width: 1 + seeded(i + 900) * 1.8, height: 1 + seeded(i + 900) * 1.8)
                    .position(
                        x: seeded(i) * size.width,
                        y: seeded(i + 100) * size.height
                    )
            }
        }
    }

    private func blackHolePattern(size: CGSize) -> some View {
        ZStack {
            stars(count: 70, size: size, color: .white)
            ForEach(0..<4, id: \.self) { ring in
                Ellipse()
                    .stroke(
                        Color.white.opacity(0.75 - Double(ring) * 0.16),
                        lineWidth: 2.2 - Double(ring) * 0.35
                    )
                    .frame(
                        width: size.width * (0.34 + Double(ring) * 0.17),
                        height: size.height * (0.30 + Double(ring) * 0.20)
                    )
                    .rotationEffect(.degrees(-14))
                    .position(x: size.width * 0.42, y: size.height * 0.52)
            }
            Circle()
                .fill(Color.black)
                .frame(width: size.height * 0.34, height: size.height * 0.34)
                .overlay(Circle().stroke(Color.white.opacity(0.85), lineWidth: 1.4))
                .position(x: size.width * 0.42, y: size.height * 0.52)
        }
    }

    private func lightningPattern(size: CGSize) -> some View {
        let bolts: [[CGPoint]] = [
            [CGPoint(x: 0.08, y: 0.05), CGPoint(x: 0.22, y: 0.38), CGPoint(x: 0.15, y: 0.42),
             CGPoint(x: 0.34, y: 0.78), CGPoint(x: 0.28, y: 0.82), CGPoint(x: 0.42, y: 1.0)],
            [CGPoint(x: 0.55, y: 0.0), CGPoint(x: 0.47, y: 0.30), CGPoint(x: 0.58, y: 0.36),
             CGPoint(x: 0.50, y: 0.66), CGPoint(x: 0.62, y: 0.72), CGPoint(x: 0.56, y: 1.0)],
            [CGPoint(x: 0.92, y: 0.08), CGPoint(x: 0.80, y: 0.34), CGPoint(x: 0.88, y: 0.40),
             CGPoint(x: 0.74, y: 0.74), CGPoint(x: 0.82, y: 0.80), CGPoint(x: 0.72, y: 1.0)],
            [CGPoint(x: 0.22, y: 0.38), CGPoint(x: 0.36, y: 0.30), CGPoint(x: 0.47, y: 0.30)],
            [CGPoint(x: 0.80, y: 0.34), CGPoint(x: 0.68, y: 0.48), CGPoint(x: 0.58, y: 0.36)]
        ]
        return ZStack {
            ForEach(0..<bolts.count, id: \.self) { index in
                Path { path in
                    let points = bolts[index]
                    guard let first = points.first else { return }
                    path.move(to: CGPoint(x: first.x * size.width, y: first.y * size.height))
                    for point in points.dropFirst() {
                        path.addLine(to: CGPoint(x: point.x * size.width, y: point.y * size.height))
                    }
                }
                .stroke(
                    Color.white.opacity(index < 3 ? 0.95 : 0.65),
                    style: StrokeStyle(lineWidth: index < 3 ? 2.0 : 1.3, lineCap: .round, lineJoin: .round)
                )
                .shadow(color: .white.opacity(0.55), radius: 3)
            }
        }
    }

    private func violetPattern(size: CGSize) -> some View {
        ZStack {
            RadialGradient(
                colors: [Color(hex: "C026D3").opacity(0.75), Color.clear],
                center: UnitPoint(x: 0.25, y: 1.05),
                startRadius: 2, endRadius: max(size.width, size.height) * 0.75
            )
            RadialGradient(
                colors: [Color(hex: "7C3AED").opacity(0.8), Color.clear],
                center: UnitPoint(x: 0.85, y: 1.1),
                startRadius: 2, endRadius: max(size.width, size.height) * 0.8
            )
            stars(count: 26, size: size, color: Color(hex: "E9D5FF"))
        }
    }

    private func dotsPattern(size: CGSize) -> some View {
        let columns = 22
        let rows = 7
        return ZStack {
            ForEach(0..<(columns * rows), id: \.self) { index in
                let column = index % columns
                let row = index / columns
                let wave = 0.5 + 0.5 * sin(Double(column) * 0.55 + Double(row) * 0.9)
                Circle()
                    .fill(Color(hex: "E879F9").opacity(0.18 + wave * 0.75))
                    .frame(width: 2.2 + wave * 2.4, height: 2.2 + wave * 2.4)
                    .position(
                        x: (Double(column) + 0.5) / Double(columns) * size.width,
                        y: (Double(row) + 0.5) / Double(rows) * size.height
                    )
            }
        }
    }

    private func codePattern(size: CGSize) -> some View {
        let columns = ["10110", "01101", "11010", "00111", "10101", "01011", "11100", "10010",
                       "01110", "11001", "10100", "01010"]
        return HStack(alignment: .top, spacing: 0) {
            ForEach(0..<columns.count, id: \.self) { index in
                Text(columns[index].map(String.init).joined(separator: "\n"))
                    .font(.system(size: 7, weight: .bold, design: .monospaced))
                    .foregroundColor(Color(hex: "4ADE80").opacity(0.35 + seeded(index + 40) * 0.6))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .offset(y: CGFloat(seeded(index + 80)) * -14)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .clipped()
    }
}

// MARK: - Ô xem trước trong thư viện (viên đảo + lỗ camera đen như ảnh mẫu)

struct IslandSkinPreview: View {
    let skin: IslandSkin

    var body: some View {
        ZStack {
            IslandSkinBackground(skin: skin, cornerRadius: 27)
            HStack(spacing: 10) {
                Capsule()
                    .fill(Color.black)
                    .frame(maxWidth: .infinity)
                Circle()
                    .fill(Color.black)
                    .frame(width: 38, height: 38)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .frame(height: 54)
    }
}
