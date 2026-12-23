import SwiftUI

extension View {
    
    /// Centers the view horizontally and vertically in the available space.
    func centered() -> some View {
        self
            .centered(axis: .horizontal)
            .centered(axis: .vertical)
    }
    
    /// Centers the view in the available space along the specified axis.
    func centered(axis: Axis) -> some View {
        let container: any View
        switch axis {
        case .horizontal:
            container = HStack {
                Spacer()
                self
                Spacer()
            }
        case .vertical:
            container = VStack {
                Spacer()
                self
                Spacer()
            }
        }
        
        return container.erasedToAnyView()
    }
    
    /// Pins the view to one of the edges.
    func pin(to edge: Edge) -> some View {
        let container: any View
        switch edge {
        case .leading:
            container = HStack {
                self
                Spacer()
            }
        case .trailing:
            container = HStack {
                Spacer()
                self
            }
        case .top:
            container = VStack {
                self
                Spacer()
            }
        case .bottom:
            container = VStack {
                Spacer()
                self
            }
        }
        
        return container.erasedToAnyView()
    }
}
