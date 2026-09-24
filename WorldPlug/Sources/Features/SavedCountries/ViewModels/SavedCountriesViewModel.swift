import Analytics
import Foundation
import Observation
import Repository

// MARK: - SavedCountriesViewModel

@Observable
@MainActor
final class SavedCountriesViewModel {
    private let premiumEntitlement: any PremiumEntitlementProviding
    private let travelPreferencesStore: any TravelPreferencesStoring
    private let homeCountryViewModel: any HomeCountryViewModelType
    private let analyticsTracker: any AnalyticsTracker

    private(set) var countries: [Country] = []
    private(set) var savedCountries: [Country] = []
    private(set) var freeLimitHintSavedCountryCount: Int?
    private(set) var removalFeedbackTrigger = 0
    var selectedCountry: Country?

    init(
        premiumEntitlement: any PremiumEntitlementProviding,
        travelPreferencesStore: any TravelPreferencesStoring,
        homeCountryViewModel: any HomeCountryViewModelType,
        analyticsTracker: any AnalyticsTracker
    ) {
        self.premiumEntitlement = premiumEntitlement
        self.travelPreferencesStore = travelPreferencesStore
        self.homeCountryViewModel = homeCountryViewModel
        self.analyticsTracker = analyticsTracker

        refreshSavedCountries()
    }

    var homeCountryCode: String { homeCountryViewModel.homeCountryCode }

    func updateCountries(_ countries: [Country]) {
        self.countries = countries
        refreshSavedCountries()
    }

    /// Updates the values rendered by the list when either source changes. Keeping these derived
    /// values in the model prevents a dictionary build and a filtering pass on every view update.
    func refreshSavedCountries() {
        let savedCountryCodes = travelPreferencesStore.savedCountryCodes
        let countriesByCode = Dictionary(uniqueKeysWithValues: countries.map { ($0.code, $0) })
        savedCountries = savedCountryCodes.compactMap { countriesByCode[$0] }

        guard SavedCountryLimit.remaining(
            savedCountryCodes: savedCountryCodes,
            isPremium: premiumEntitlement.isPremium
        ) != nil else {
            freeLimitHintSavedCountryCount = nil
            return
        }

        freeLimitHintSavedCountryCount = savedCountryCodes.count
    }

    func freeLimitHint(locale: Locale) -> String? {
        guard let freeLimitHintSavedCountryCount else {
            return nil
        }

        // The localized resource uses `%d` placeholders, so these must remain integer arguments.
        // Passing pre-formatted `String`s makes `String(format:)` interpret their memory addresses
        // as integers, which produces an implausibly large count in the UI.
        return LocalizationKeys.savedCountriesFreeLimit.string(
            freeLimitHintSavedCountryCount,
            SavedCountryLimit.free,
            locale: locale
        )
    }

    func screenAppeared() {
        analyticsTracker.screen(.savedCountries)
    }

    func removeSavedCountry(code: String) {
        guard travelPreferencesStore.isSavedCountry(code: code) else {
            return
        }

        travelPreferencesStore.toggleSavedCountry(code: code)
        if selectedCountry?.code == code {
            selectedCountry = nil
        }
        refreshSavedCountries()
        removalFeedbackTrigger += 1
    }
}
