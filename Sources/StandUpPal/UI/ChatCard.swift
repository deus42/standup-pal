import AppKit
import SwiftUI

/// The pet speaks up on a small corner card when it isn't walking on the Dock. It closes
/// itself after a few seconds, or on a click.
@MainActor
final class ChatCardController {
    private var panel: NSPanel?
    private var finish: DispatchWorkItem?

    var contentView: NSView? { panel?.contentView }

    func show(_ text: String, for seconds: TimeInterval) {
        close()
        let view = ChatCardView(text: text, onClose: { [weak self] in self?.close() })
            .environmentObject(AppStore.shared)
        panel = CornerCard.present(view)

        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.close() } }
        finish = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    func close() {
        finish?.cancel()
        finish = nil
        guard let panel else { return }
        self.panel = nil
        CornerCard.dismiss(panel)
    }
}

struct ChatCardView: View {
    @EnvironmentObject var store: AppStore
    let text: String
    var onClose: () -> Void

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            HStack(spacing: 12) {
                Group {
                    if store.settings.petEnabled {
                        PetCanvas(look: Scheduler.shared.dressedLook(at: timeline.date), mood: .happy,
                                  t: timeline.date.timeIntervalSince1970.truncatingRemainder(dividingBy: 86_400),
                                  effects: true)
                    } else {
                        Text("💬").font(.system(size: 30))
                    }
                }
                .frame(width: 60, height: 60)
                Text(text)
                    .font(.system(size: 13.5, weight: .medium, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.leading, 12)
            .padding(.trailing, 30)
            .padding(.vertical, 12)
            .frame(width: 330)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onClose)
        .overlay(alignment: .topTrailing) {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .frame(width: 18, height: 18)
                    .background(Circle().fill(Color.primary.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .padding(9)
        }
        .environment(\.locale, L10n.locale)
        .id(store.settings.language)
    }
}
