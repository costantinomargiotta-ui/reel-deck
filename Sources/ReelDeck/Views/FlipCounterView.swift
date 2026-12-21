import DeckCore
import SwiftUI

/// Contatore a rulli MM:SS.
struct FlipCounterView: View {
    var seconds: Double
    var label: String

    var body: some View {
        let digits = TimeFormat.counterDigits(seconds)
        VStack(spacing: 10) {
            HStack(spacing: 3) {
                cell(digits[0])
                cell(digits[1])
                Text(":")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(white: 0.75))
                    .frame(width: 8)
                cell(digits[2])
                cell(digits[3])
            }
            .padding(5)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color(white: 0.07)))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(white: 0.45), lineWidth: 1))
            .shadow(color: .black.opacity(0.4), radius: 2, y: 1)
            Text(label).engraved(9, tracking: 3)
        }
    }

    private func cell(_ digit: Int) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 2)
                .fill(LinearGradient(colors: [Color(white: 0.2), Color(white: 0.1), Color(white: 0.2)], startPoint: .top, endPoint: .bottom))
            Text("\(digit)")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(Color(white: 0.95))
                .contentTransition(.numericText())
                .animation(.easeInOut(duration: 0.25), value: digit)
            Rectangle().fill(Color.black.opacity(0.5)).frame(height: 1)
        }
        .frame(width: 24, height: 32)
        .clipped()
    }
}
