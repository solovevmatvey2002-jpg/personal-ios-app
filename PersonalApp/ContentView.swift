import SwiftUI
import Combine
import Foundation

struct Note: Identifiable, Codable, Equatable {
    let id: UUID
    var text: String
    var createdAt: Date
}

final class NotesStore: ObservableObject {
    @Published var notes: [Note] = []

    private let storageKey = "personal_notes"

    init() {
        load()
    }

    func add(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        notes.insert(Note(id: UUID(), text: trimmed, createdAt: Date()), at: 0)
        save()
    }

    func delete(at offsets: IndexSet) {
        notes.remove(atOffsets: offsets)
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(notes) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([Note].self, from: data) else {
            return
        }
        notes = saved
    }
}

struct ContentView: View {
    @StateObject private var store = NotesStore()
    @State private var newNote = ""
    @State private var isAdding = false

    var body: some View {
        NavigationStack {
            Group {
                if store.notes.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "note.text")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("Пока пусто")
                            .font(.headline)
                        Text("Нажми +, чтобы добавить первую заметку")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(store.notes) { note in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(note.text)
                                Text(note.createdAt, style: .date)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .onDelete(perform: store.delete)
                    }
                }
            }
            .navigationTitle("Мои заметки")
            .toolbar {
                Button {
                    isAdding = true
                } label: {
                    Image(systemName: "plus")
                }
            }
            .sheet(isPresented: $isAdding) {
                AddNoteView(text: $newNote) { text in
                    store.add(text)
                    newNote = ""
                    isAdding = false
                }
            }
        }
    }
}

struct AddNoteView: View {
    @Binding var text: String
    var onSave: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                TextField("Текст заметки", text: $text, axis: .vertical)
                    .lineLimit(3...6)
            }
            .navigationTitle("Новая заметка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        onSave(text)
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
