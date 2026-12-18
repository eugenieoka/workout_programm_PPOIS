import SwiftUI

extension View {
    func errorAlert(_ message: Binding<String?>) -> some View {
        alert(
            WorkoutStrings.errorAlertTitle,
            isPresented: Binding(
                get: { message.wrappedValue != nil },
                set: { isPresented in
                    if !isPresented {
                        message.wrappedValue = nil
                    }
                }
            )
        ) {
            Button(WorkoutStrings.ok, role: .cancel) {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }
}
