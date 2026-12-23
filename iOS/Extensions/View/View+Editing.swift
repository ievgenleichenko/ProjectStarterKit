import SwiftUI

extension View {
    
    /// Dismisses keyboard when the user taps outside of it.
    func endsEditingOnTap() -> some View {
        modifier(EndEditingOnTapModifier())
    }
}

private struct EndEditingOnTapModifier: ViewModifier {
    
    func body(content: Content) -> some View {
        content
            .onTapGesture {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
    }
}
