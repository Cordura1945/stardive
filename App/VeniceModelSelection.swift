import Foundation
import SwiftUI

struct VeniceModelSelection: View {
    @EnvironmentObject private var session: SessionController
    @State private var showingModels = false

    var body: some View {
        Button {
            showingModels = true
        } label: {
            HStack {
                Label("Venice model", systemImage: "hand.tap")
                Spacer()
                Text(session.veniceModelID.isEmpty ? "Select" : session.veniceModelID)
                    .lineLimit(2)
                    .foregroundStyle(.tint)
            }
        }
        .buttonStyle(.plain)
        .frame(minHeight: 48)
        .sheet(isPresented: $showingModels) { VeniceModelsView() }
    }
}

private struct VeniceModelsView: View {
    @EnvironmentObject private var session: SessionController
    @Environment(\.dismiss) private var dismiss
    @State private var models: [VeniceModel] = []
    @State private var issue = ""
    @State private var loading = false
    @State private var search = ""
    @State private var manual = ""

    var body: some View {
        NavigationStack {
            List {
                if loading { ProgressView("Loading vision models…") }
                if !issue.isEmpty { Text(issue).foregroundStyle(.secondary) }
                Section("Vision models") {
                    ForEach(models.filter { search.isEmpty || $0.id.localizedCaseInsensitiveContains(search) || $0.name.localizedCaseInsensitiveContains(search) }) { model in
                        Button {
                            session.veniceModelID = model.id
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(model.name)
                                    Text(model.id).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if session.veniceModelID == model.id { Image(systemName: "checkmark") }
                            }
                        }
                    }
                }
                Section("Manual model ID") {
                    TextField("Venice model ID", text: $manual)
                        .autocorrectionDisabled().textInputAutocapitalization(.never)
                    Button("Use model") {
                        session.veniceModelID = manual.trimmingCharacters(in: .whitespacesAndNewlines)
                        dismiss()
                    }
                    .disabled(manual.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    Text("Choose a model supporting image inputs. Requests go directly to Venice; its charges may apply.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .searchable(text: $search)
            .navigationTitle("Venice Direct")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .task { await reload() }
            .refreshable { await reload() }
        }
    }

    @MainActor private func reload() async {
        guard !loading else { return }
        guard let key = SecretStore.get(.venice) else { issue = "Add a Venice API key in Settings."; return }
        loading = true
        defer { loading = false }
        do {
            models = try await VeniceModel.fetch(key: key)
            issue = models.isEmpty ? "No vision-capable models returned." : ""
        } catch { issue = "Could not load Venice models. Check your key or enter a model ID manually." }
    }
}

struct VeniceModel: Identifiable, Equatable {
    let id: String
    let name: String

    static func parse(_ data: Data) throws -> [VeniceModel] {
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let rows = json?["data"] as? [[String: Any]] else { throw URLError(.cannotParseResponse) }
        return rows.compactMap { row -> VeniceModel? in
            guard let id = row["id"] as? String,
                  let spec = row["model_spec"] as? [String: Any],
                  spec["offline"] as? Bool != true,
                  (spec["capabilities"] as? [String: Any])?["supportsVision"] as? Bool == true
            else { return nil }
            return VeniceModel(id: id, name: spec["name"] as? String ?? id)
        }.sorted { $0.name < $1.name }
    }

    static func fetch(key: String) async throws -> [VeniceModel] {
        var request = URLRequest(url: URL(string: "https://api.venice.ai/api/v1/models?type=text")!, timeoutInterval: 15)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        let (data, response) = try await session.data(for: request, delegate: NoRedirects())
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try parse(data)
    }
}
