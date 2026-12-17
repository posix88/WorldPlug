import Foundation
import Observation
import Repository

// MARK: - DeviceLibraryViewModelType

@MainActor
protocol DeviceLibraryViewModelType: Observable {
    var devices: [PackDevice] { get }
    var isEditorPresented: Bool { get set }
    var editingDevice: PackDevice? { get }

    func addDevice()
    func editDevice(_ device: PackDevice)
    func saveDevice(_ device: PackDevice)
    func removeDevice(id: UUID)
}

// MARK: - DeviceLibraryViewModel

@Observable
@MainActor
final class DeviceLibraryViewModel: DeviceLibraryViewModelType {
    private let travelPreferencesStore: any TravelPreferencesStoring

    var isEditorPresented = false
    private(set) var editingDevice: PackDevice?

    init(travelPreferencesStore: any TravelPreferencesStoring) {
        self.travelPreferencesStore = travelPreferencesStore
    }

    var devices: [PackDevice] {
        travelPreferencesStore.deviceLibrary.sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    func addDevice() {
        editingDevice = nil
        isEditorPresented = true
    }

    func editDevice(_ device: PackDevice) {
        editingDevice = device
        isEditorPresented = true
    }

    func saveDevice(_ device: PackDevice) {
        travelPreferencesStore.saveLibraryDevice(device)
    }

    func removeDevice(id: UUID) {
        travelPreferencesStore.removeLibraryDevice(id: id)
    }
}
