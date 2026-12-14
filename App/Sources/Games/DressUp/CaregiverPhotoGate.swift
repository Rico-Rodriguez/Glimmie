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

    @Environment(\.dynamicTypeSize) private var typeSize
    @AccessibilityFocusState private var focusAnswer: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Label("Grown-ups only", systemImage: "lock.fill")
                    .font(.headline).accessibilityAddTraits(.isHeader)
                Text("A copy will go to Photos. Choose Back to keep it only in Glimmie.")
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                if tried {
                    Text("That answer didn’t match. Try the new question or go back.")
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("What is \(challenge.left) × \(challenge.right)?").font(.title3)
                    .accessibilityHidden(true)
                TextField("Answer", text: $answer)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.numberPad)
                    .accessibilityLabel("What is \(challenge.left) times \(challenge.right)?")
                    .accessibilityHint(tried ? "The previous answer did not match. Enter the new answer." : "Enter your answer to allow one copy.")
                    .accessibilityFocused($focusAnswer)
                    .accessibilityIdentifier("photoGate.answer")
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 14)) : AnyLayout(HStackLayout(spacing: 14))
                layout {
                    Button("Back") { dismiss() }
                        .buttonStyle(.bordered)
                    Button("Save copy") {
                        guard !approved else { return }
                        guard let authorization = challenge.authorize(answer) else {
                            tried = true
                            answer = ""
                            challenge = .random()
                            focusAnswer = true
                            return
                        }
                        approved = true
                        request.approved(authorization)
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(answer.isEmpty || approved)
                    .accessibilityIdentifier("photoGate.approve")
                }
                .controlSize(.large)
            }
            .frame(maxWidth: 420)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

// Present the permission prompt (and any failure alert) only after the
// caregiver sheet has finished dismissing. A swipe or Back approves nothing.
private struct PhotoExportSheet: ViewModifier {
    @Binding var request: CaregiverPhotoGate.Request?
    @Binding var result: PhotoExportResult?
    @State private var pending: (@MainActor () -> Void)?

    func body(content: Content) -> some View {
        content.sheet(item: $request, onDismiss: {
            let action = pending
            pending = nil
            Task { @MainActor in action?() }
        }) { job in
            CaregiverPhotoGate(request: .init { token in
                pending = { job.approved(token) }
            })
        }
        .alert(result?.title ?? "Photos", isPresented: Binding(
            get: { result != nil }, set: { if !$0 { result = nil } }
        )) {
            Button(result == .saved ? "OK" : "Keep in Glimmie", role: .cancel) { result = nil }
        } message: {
            Text(result?.message ?? "")
        }
    }
}

extension View {
    func photoExportSheet(_ request: Binding<CaregiverPhotoGate.Request?>, result: Binding<PhotoExportResult?>) -> some View {
        modifier(PhotoExportSheet(request: request, result: result))
    }
}
