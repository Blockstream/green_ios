import SwiftUI

extension View {
    func appScreenPadding() -> some View {
        self
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 14) // 14pt + 34pt safe area = 48pt from bottom frame
    }

    func appSheetPadding() -> some View {
        self
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
    }
}
