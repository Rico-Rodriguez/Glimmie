import SwiftUI

/// Local parental friction for an export, not account authentication. No preference, answer,
/// or permission is retained in the game. The system Photos permission remains authoritative.
struct CaregiverPhotoGate: View {
    struct Challenge {
        let left: Int
        let right: Int

        func authorize(_ response: String) -> Authorization? {
            guard Int(response.trimmingCharacters(in: .whitespacesAndNewlines)) == left * right else { return nil }
            return Authorization()
        }

        static func random() -> Self {
            Self(left: Int.random(in: 6...9), right: Int.random(in: 4...9))
        }
    }

    final class Authorization {
        private var used = false
        fileprivate init() {}

        func consume() -> Bool {
            guard !used else { return false }
            used = true
            return true
        }
    }

    struct Request: Identifiable {
        let id = UUID()
        let approved: @MainActor (Authorization) -> Void
    }

    let request: Request
    @Environment(\.dismiss) private var dismiss
    @State private var challenge = Challenge.random()
    @State private var answer = ""
    @State private var tried = false
    @State private var approved = false

    var body: some View {
        VStack(spacing: 12) {
            Label("Grown-ups only", systemImage: "lock.fill").font(.headline)
            Text("This saves a copy outside Glimmie. The picture stays in the game either way.")
                .multilineTextAlignment(.center)
            TextField("What is \(challenge.left) × \(challenge.right)?", text: $answer)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.numberPad)
                .accessibilityIdentifier("photoGate.answer")
            if tried { Text("That answer didn’t match. You can try again or go back.").font(.footnote) }
            HStack {
                Button("Back") { dismiss() }
                    .buttonStyle(.bordered)
                Button("Save copy") {
                    guard !approved else { return }
                    guard let authorization = challenge.authorize(answer) else {
                        tried = true
                        answer = ""
                        challenge = .random()
                        return
                    }
                    approved = true
                    dismiss()
                    request.approved(authorization)
                }
                .buttonStyle(.borderedProminent)
                .disabled(answer.isEmpty || approved)
                .accessibilityIdentifier("photoGate.approve")
            }
        }
        .padding(24)
        .frame(maxWidth: 420)
    }
}

extension View {
    func photoExportFeedback(_ result: Binding<Bool?>) -> some View {
        alert(result.wrappedValue == true ? "Saved to Photos" : "Couldn’t save to Photos",
              isPresented: Binding(get: { result.wrappedValue != nil }, set: { if !$0 { result.wrappedValue = nil } })) {
            Button("OK", role: .cancel) { result.wrappedValue = nil }
        } message: {
            Text(result.wrappedValue == true ? "Your copy is in the device’s Photos app." :
                 "The picture is still in Glimmie. A grown-up can check Photos permissions and try again.")
        }
    }
}
