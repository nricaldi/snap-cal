import PhotosUI
import SwiftUI
import UIKit

struct ImportView: View {
    @ObservedObject var viewModel: SnapCalViewModel

    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isShowingCamera = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                imagePreview
                nameCard
                actionsCard
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $isShowingCamera) {
            CameraPicker(image: $viewModel.selectedImage)
        }
        .task(id: selectedPhoto) {
            guard let selectedPhoto else { return }
            guard let data = try? await selectedPhoto.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                return
            }
            viewModel.selectedImage = image
        }
    }

    private var imagePreview: some View {
        Group {
            if let image = viewModel.selectedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(height: 260)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .frame(height: 220)
                    .overlay {
                        VStack(spacing: 10) {
                            Image(systemName: "calendar.badge.plus")
                                .font(.system(size: 40))
                                .foregroundStyle(.tint)
                            Text("Choose a schedule image")
                                .font(.headline)
                            Text("Import a photo or take a new one, then SnapCal will extract the events that look like yours.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 28)
                        }
                    }
            }
        }
        .animation(.default, value: viewModel.selectedImage)
    }

    private var nameCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your name")
                .font(.headline)
            TextField("Miranda", text: $viewModel.targetPerson)
                .textInputAutocapitalization(.words)
                .disableAutocorrection(true)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )
            Text("SnapCal uses this to keep multi-person schedules focused on events that are likely yours.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(.systemBackground))
        )
    }

    private var actionsCard: some View {
        VStack(spacing: 14) {
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                Label("Choose from Library", systemImage: "photo.on.rectangle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)

            Button {
                isShowingCamera = true
            } label: {
                Label("Use Camera", systemImage: "camera")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)

            Button {
                Task {
                    await viewModel.extractEvents()
                }
            } label: {
                Label("Extract Events", systemImage: "sparkles.rectangle.stack")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!viewModel.canExtract)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(.systemBackground))
        )
    }
}
