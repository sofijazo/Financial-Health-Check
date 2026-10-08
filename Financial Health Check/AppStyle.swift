//
//  AppStyle.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 6. 10. 2026..
//

import SwiftUI

// used to keep the ui consistent and simplify the ui changes
enum AppStyle {
    enum Colors {
        static let primary = Color(hex: 0x5D36F5)
        static let primaryPressed = Color(hex: 0x4B25D1)
        static let primarySubtle = Color(hex: 0xF2EEFE)

        static let textPrimary = Color(hex: 0x140B32)
        static let textSecondary = Color(hex: 0x675F8E)

        static let surface = Color.white
        static let onPrimary = Color.white
        static let border = Color(hex: 0xE2E0EA)
        static let selectedBorder = Color(hex: 0x2B175A)
        static let error = Color(hex: 0xEB4476)

        static let pulsatingIconGradient = LinearGradient(
            colors: [primary, Color(hex: 0x1D0B4C)],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    enum Fonts {
        static let viewTitle = Font.system(size: 36, weight: .bold) 
        static let questionTitle = Font.system(size: 24, weight: .semibold)
        static let score = Font.system(size: 48, weight: .bold)
        static let body = Font.system(size: 16)
        static let caption = Font.system(size: 14)
        static let button = Font.system(size: 16, weight: .medium)
        static let buttonIcon = Font.system(size: 14, weight: .semibold)
        static let answerIcon = Font.system(size: 20)
    }

    // bit arbitrary; returnHere
    enum Layout {
        static let compactSpacing: CGFloat = 4
        static let inlineSpacing: CGFloat = 8
        static let standardPadding: CGFloat = 16
        static let screenPadding: CGFloat = 24
        static let sectionSpacing: CGFloat = 32
        static let controlSpacing: CGFloat = 12
        static let bottomActionPadding: CGFloat = 12
        static let heroSpacing: CGFloat = 48
        static let resultFeedbackSpacing: CGFloat = 40

        static let controlHeight: CGFloat = 56
        static let answerHeight: CGFloat = 64
        static let controlRadius: CGFloat = 12
        static let controlHorizontalPadding: CGFloat = 16

        static let borderWidth: CGFloat = 1
        static let emphasizedBorderWidth: CGFloat = 2
        static let secondaryButtonBorderWidth: CGFloat = 1.5

        static let answerIndicatorSize: CGFloat = 24
        static let answerIndicatorDotSize: CGFloat = 8

        static let pulsatingIconSize: CGFloat = 128
        static let pulsatingHaloSize: CGFloat = 192
        static let growthIconSize: CGFloat = 64

        static let scoreRingSize: CGFloat = 256
        static let scoreRingWidth: CGFloat = 22
    }

    enum Motion {
        static let sharedElementSpringResponse = 0.65
        static let sharedElementDampingFraction = 0.85
        static let haloDuration = 1.8
        static let scoreRingDuration = 1.4

        static let haloExpandedScale: CGFloat = 1.2
        static let haloContractedScale: CGFloat = 0.9
        static let hiddenIconScale: CGFloat = 0.8
        static let scoreRingStartAngle = Angle.degrees(-90)
    }

    enum Opacity {
        static let disabled = 0.5
        static let expandedHalo = 0.65
    }
}

struct AppButtonStyle: ButtonStyle {
    enum Kind {
        case primary
        case secondary
    }

    @Environment(\.isEnabled) private var isEnabled

    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppStyle.Fonts.button)
            .foregroundStyle(foregroundColor)
            .frame(maxWidth: .infinity, minHeight: AppStyle.Layout.controlHeight)
            .background(backgroundColor(isPressed: configuration.isPressed))
            .overlay {
                if kind == .secondary {
                    Capsule()
                        .strokeBorder(
                            AppStyle.Colors.primary,
                            lineWidth: AppStyle.Layout.secondaryButtonBorderWidth
                        )
                }
            }
            .clipShape(Capsule())
            .contentShape(Capsule())
            .opacity(isEnabled ? 1 : AppStyle.Opacity.disabled)
    }

    private var foregroundColor: Color {
        kind == .primary ? AppStyle.Colors.onPrimary : AppStyle.Colors.primary
    }

    private func backgroundColor(isPressed: Bool) -> Color {
        switch kind {
        case .primary:
            isPressed ? AppStyle.Colors.primaryPressed : AppStyle.Colors.primary
        case .secondary:
            isPressed ? AppStyle.Colors.primarySubtle : AppStyle.Colors.surface
        }
    }
}

struct AnswerOptionStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppStyle.Fonts.caption)
            .foregroundStyle(AppStyle.Colors.textPrimary)
            .padding(.horizontal, AppStyle.Layout.controlHorizontalPadding)
            .frame(maxWidth: .infinity, minHeight: AppStyle.Layout.answerHeight)
            .background(isSelected || configuration.isPressed ? AppStyle.Colors.primarySubtle : AppStyle.Colors.surface
            )
            .overlay {
                RoundedRectangle(cornerRadius: AppStyle.Layout.controlRadius)
                    .strokeBorder(
                        isSelected ? AppStyle.Colors.selectedBorder : AppStyle.Colors.border,
                        lineWidth: isSelected ? AppStyle.Layout.emphasizedBorderWidth : AppStyle.Layout.borderWidth
                    )
            }
            .clipShape(
                RoundedRectangle(cornerRadius: AppStyle.Layout.controlRadius)
            )
    }
}

struct AppTextFieldStyle: TextFieldStyle {
    let isError: Bool

    init(isError: Bool = false) {
        self.isError = isError
    }
    
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .font(AppStyle.Fonts.caption)
            .foregroundStyle(AppStyle.Colors.textPrimary)
            .padding(.horizontal, AppStyle.Layout.controlHorizontalPadding)
            .frame(minHeight: AppStyle.Layout.controlHeight)
            .background(AppStyle.Colors.surface)
            .overlay {
                RoundedRectangle(cornerRadius: AppStyle.Layout.controlRadius)
                    .strokeBorder(
                        isError ? AppStyle.Colors.error : AppStyle.Colors.border,
                        lineWidth: isError ? AppStyle.Layout.emphasizedBorderWidth : AppStyle.Layout.borderWidth
                    )
            }
            .clipShape(
                RoundedRectangle(cornerRadius: AppStyle.Layout.controlRadius)
            )
    }
}

// quick color conversion
private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
