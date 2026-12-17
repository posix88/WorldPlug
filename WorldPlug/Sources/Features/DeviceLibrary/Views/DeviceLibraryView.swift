import Repository
import SwiftUI

// MARK: - DeviceLibraryView

struct DeviceLibraryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: DeviceLibraryViewModel
    @State private var editorPath: [PackDeviceEditorRoute] = []
    @State private var scannedValues: DeviceLabelValues?
    private let premiumEntitlement: any PremiumEntitlementProviding
    private let selectedDeviceProfileIDs: Set<UUID>
    private let onSelectDevice: ((PackDevice) -> Void)?

    init(
        travelPreferencesStore: any TravelPreferencesStoring,
        premiumEntitlement: any PremiumEntitlementProviding,
        selectedDeviceProfileIDs: Set<UUID> = [],
        onSelectDevice: ((PackDevice) -> Void)? = nil
    ) {
        _viewModel = State(
            initialValue: DeviceLibraryViewModel(travelPreferencesStore: travelPreferencesStore)
        )
        self.premiumEntitlement = premiumEntitlement
        self.selectedDeviceProfileIDs = selectedDeviceProfileIDs
        self.onSelectDevice = onSelectDevice
    }

    var body: some View {
        @Bindable var viewModel = viewModel

        List {
            if viewModel.devices.isEmpty {
                Section {
                    ContentUnavailableView {
                        Label(
                            LocalizationKeys.deviceLibraryEmptyTitle,
                            systemImage: "bolt.horizontal.circle"
                        )
                    } description: {
                        Text(LocalizationKeys.deviceLibraryEmptyDescription)
                    }
                }
                .groupedCellSurface()
            } else {
                Section {
                    ForEach(viewModel.devices) { device in
                        DeviceLibraryRow(
                            device: device,
                            isAlreadyAdded: onSelectDevice != nil
                                && selectedDeviceProfileIDs.contains(device.id),
                            accessibilityHint: selectedDeviceProfileIDs.contains(device.id)
                                ? LocalizationKeys.deviceLibraryAlreadyAddedHint
                                : onSelectDevice == nil
                                ? LocalizationKeys.deviceLibraryEditHint
                                : LocalizationKeys.deviceLibrarySelectHint
                        ) {
                            if let onSelectDevice {
                                onSelectDevice(device)
                                dismiss()
                            } else {
                                viewModel.editDevice(device)
                            }
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button {
                                viewModel.editDevice(device)
                            } label: {
                                Label(LocalizationKeys.deviceLibraryEdit, systemImage: "pencil")
                            }
                            .accessibilityHint(LocalizationKeys.deviceLibraryEditHint)

                            Button(role: .destructive) {
                                viewModel.removeDevice(id: device.id)
                            } label: {
                                Label(LocalizationKeys.deviceLibraryDelete, systemImage: "trash")
                            }
                        }
                    }
                }
                .groupedCellSurface()
            }
        }
        .scrollContentBackground(.hidden)
        .background { AppMeshBackground() }
        .navigationTitle(
            onSelectDevice == nil
                ? LocalizationKeys.deviceLibraryTitle
                : LocalizationKeys.deviceLibrarySelectTitle
        )
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if onSelectDevice != nil {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Label(LocalizationKeys.generalClose, systemImage: "xmark")
                    }
                    .accessibilityHint(LocalizationKeys.deviceLibraryDismissHint)
                }
            }

            ToolbarItem(placement: .primaryAction) {
                Button(action: viewModel.addDevice) {
                    Label(LocalizationKeys.deviceLibraryAdd, systemImage: "plus")
                }
                .accessibilityHint(LocalizationKeys.deviceLibraryCreateHint)
            }
        }
        .sheet(isPresented: $viewModel.isEditorPresented) {
            PackDeviceEditorSheet(
                path: $editorPath,
                scannerValues: $scannedValues,
                device: viewModel.editingDevice,
                premiumEntitlement: premiumEntitlement,
                onSave: viewModel.saveDevice,
                onScanRequested: { editorPath.append(.labelScanner) }
            )
        }
        .tint(.voltTint)
    }
}

// MARK: - DeviceLibraryRow

private struct DeviceLibraryRow: View {
    let device: PackDevice
    let isAlreadyAdded: Bool
    let accessibilityHint: LocalizedStringResource
    let action: () -> Void

    private var specifications: String {
        [device.voltage, device.frequency]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: .sm) {
                Label {
                    VStack(alignment: .leading, spacing: .xs) {
                        Text(device.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.textRegular)

                        if !specifications.isEmpty {
                            Text(specifications)
                                .font(.caption)
                                .foregroundStyle(.textLight)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } icon: {
                    Image(systemName: device.symbolName)
                        .foregroundStyle(.voltTint)
                }

                if isAlreadyAdded {
                    Label(LocalizationKeys.deviceLibraryAdded, systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .fixedSize()
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isAlreadyAdded)
        .accessibilityElement(children: .combine)
        .accessibilityHint(accessibilityHint)
    }
}
