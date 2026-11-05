import SwiftUI
import SwiftData

public struct CollectionView: View {
    @ObservedObject private var db = DatabaseManager.shared
    @State private var selectedCollection: CollectionEntity?
    @State private var newName = ""
    @State private var showingCreateAlert = false
    @State private var collectionManga: [Manga] = []
    @State private var isLoading = false

    public var body: some View {
        NavigationSplitView {
            List(selection: $selectedCollection) {
                Section("Your Collections") {
                    let collections = db.getCollections()
                    ForEach(collections) { col in
                        NavigationLink(value: col) {
                            HStack {
                                Label(col.name, systemImage: "folder")
                                Spacer()
                                let count = db.getMangaIDsInCollection(collectionID: col.id).count
                                Text("\(count)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .contextMenu {
                            Button(role: .destructive) {
                                db.deleteCollection(id: col.id)
                                if selectedCollection?.id == col.id {
                                    selectedCollection = nil
                                }
                            } label: {
                                Label("Delete Collection", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Collections")
            .toolbar {
                ToolbarItem {
                    Button {
                        showingCreateAlert = true
                    } label: {
                        Label("New Collection", systemImage: "plus")
                    }
                }
            }
        } detail: {
            if let collection = selectedCollection {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text(collection.name)
                            .font(.title2.bold())
                        Spacer()
                        Button(role: .destructive) {
                            db.deleteCollection(id: collection.id)
                            selectedCollection = nil
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(.horizontal)
                    .padding(.top)

                    if isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if collectionManga.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "folder.badge.questionmark")
                                .font(.system(size: 36))
                                .foregroundColor(.secondary)
                            Text("No manga added to this collection yet.")
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 200))], spacing: 16) {
                                ForEach(collectionManga) { manga in
                                    MangaCardView(manga: manga) {
                                        AppConfiguration.shared.openMangaDetails(manga)
                                    }
                                }
                            }
                            .padding()
                        }
                    }
                }
                .task(id: collection.id) {
                    await loadCollectionManga(collection: collection)
                }
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "folder")
                        .font(.system(size: 44))
                        .foregroundColor(.secondary)
                    Text("Select or create a collection")
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
            }
        }
        .alert("New Collection", isPresented: $showingCreateAlert) {
            TextField("Collection Name", text: $newName)
            Button("Cancel", role: .cancel) { newName = "" }
            Button("Create") {
                if !newName.trimmingCharacters(in: .whitespaces).isEmpty {
                    let col = db.createCollection(name: newName)
                    selectedCollection = col
                    newName = ""
                }
            }
        }
    }

    private func loadCollectionManga(collection: CollectionEntity) async {
        isLoading = true
        let ids = db.getMangaIDsInCollection(collectionID: collection.id)
        var list: [Manga] = []

        for id in ids {
            if let entity = db.getManga(mangaDexID: id) {
                list.append(Manga(
                    id: entity.mangaDexID,
                    title: entity.title,
                    description: entity.descriptionText ?? "",
                    coverURL: entity.coverURL.flatMap { URL(string: $0) },
                    author: entity.author,
                    artist: entity.artist,
                    status: entity.status
                ))
            } else if let remote = try? await MangaDexAPIClient.shared.getMangaDetails(id: id) {
                list.append(remote)
            }
        }

        self.collectionManga = list
        self.isLoading = false
    }
}
