import SwiftUI

enum AppTheme {
    // Palette inspired by the app icon (white + blue + green, light-first).
    static let background = Color(hex: 0xF5FAFF)
    static let surface = Color.white
    static let surfaceBorder = Color(hex: 0xD9E8F4)
    static let accent = Color(hex: 0x2F90D8)
    static let success = Color(hex: 0x78D58E)
    static let warning = Color(hex: 0x43B59F)
    static let danger = Color(hex: 0x2A6F95)
    static let neutral = Color(hex: 0x9CB2C3)
    static let textPrimary = Color(hex: 0x17354C)
    static let textSecondary = Color(hex: 0x4F6D83)
    static let textTertiary = Color(hex: 0x8097AA)
    static let cardShadow = Color(hex: 0xBFD6E8)

    static func color(for key: String) -> Color {
        switch key {
        case "accent": accent
        case "success": success
        case "warning": warning
        case "danger": danger
        case "primary": textPrimary
        default: neutral
        }
    }
}

struct CardContainer<Content: View>: View {
    let content: Content
    @State private var hasAppeared = false

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppTheme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(AppTheme.surfaceBorder, lineWidth: 1)
                    )
                    .shadow(color: AppTheme.cardShadow.opacity(0.25), radius: 10, x: 0, y: 5)
            )
            .opacity(hasAppeared ? 1 : 0.94)
            .offset(y: hasAppeared ? 0 : 8)
            .animation(.easeOut(duration: 0.32), value: hasAppeared)
            .onAppear {
                hasAppeared = true
            }
            .onDisappear {
                hasAppeared = false
            }
    }
}

extension View {
    func cardSurface() -> some View {
        self
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppTheme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(AppTheme.surfaceBorder, lineWidth: 1)
                    )
                    .shadow(color: AppTheme.cardShadow.opacity(0.25), radius: 10, x: 0, y: 5)
            )
    }
}

private extension Color {
    init(hex: UInt) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: 1)
    }
}
