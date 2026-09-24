import Analytics
import AppIntents
import Repository
import SwiftData
import SwiftUI

// MARK: - SavedCountriesView

/// Just the list of starred countries. It used to also host the trip planner and the
/// favorite-widget picker, and to be locked wholesale behind premium — the trip planner moved to
/// the Trips tab, the widget picker moved to Settings, and the premium gate moved to the *saving*
/// action (see `SavedCountryLimit`), so there is nothing left here but the list.
struct SavedCountriesView: View {
    @Environment(\.premiumEntitlement) private var premiumEntitlement
    @Environment(\.travelPreferencesStore) private var travelPreferencesStore
    @Environment(\.analyticsTracker) private var analyticsTracker
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Query(sort: \Country.code) private var countries: [Country]
    @State private var viewModel: SavedCountriesViewModel
    @State private var preferredCompactColumn: NavigationSplitViewColumn = .sidebar

    init(
        premiumEntitlement: any PremiumEntitlementProviding,
        travelPreferencesStore: any TravelPreferencesStoring,
        homeCountryViewModel: any HomeCountryViewModelType,
        analyticsTracker: any AnalyticsTracker
    ) {
        _viewModel = State(
            initialValue: SavedCountriesViewModel(
                premiumEntitlement: premiumEntitlement,
                travelPreferencesStore: travelPreferencesStore,
                homeCountryViewModel: homeCountryViewModel,
                analyticsTracker: analyticsTracker
            )
        )
    }

    var body: some View {
        @Bindable var viewModel = viewModel

        NavigationSplitView(
            columnVisibility: .constant(.all),
            preferredCompactColumn: $preferredCompactColumn
        ) {
            SavedCountriesContent(viewModel: viewModel)
                .navigationTitle(LocalizationKeys.savedCountriesTitle)
                .navigationBarTitleDisplayMode(.large)
                .background { AppMeshBackground() }
                .onAppear {
                    viewModel.updateCountries(countries)
                    viewModel.screenAppeared()
                }
                .onChange(of: countries.count) { _, _ in
                    viewModel.updateCountries(countries)
                }
        } detail: {
            NavigationStack {
                SavedCountryDetail(
                    selectedCountry: $viewModel.selectedCountry,
                    preferredCompactColumn: $preferredCompactColumn,
                    premiumEntitlement: premiumEntitlement,
                    travelPreferencesStore: travelPreferencesStore,
                    analyticsTracker: analyticsTracker
                )
            }
        }
        .navigationSplitViewStyle(.balanced)
        .onChange(of: travelPreferencesStore.savedCountryCodes) { _, _ in
            viewModel.refreshSavedCountries()
        }
        .onChange(of: premiumEntitlement.isPremium) { _, _ in
            viewModel.refreshSavedCountries()
        }
        .onChange(of: horizontalSizeClass) { _, sizeClass in
            guard sizeClass == .compact else {
                return
            }

            preferredCompactColumn = .sidebar
        }
        .sensoryFeedback(.success, trigger: viewModel.removalFeedbackTrigger)
    }
}

// MARK: - SavedCountriesContent

private struct SavedCountriesContent: View {
    @Bindable var viewModel: SavedCountriesViewModel
    @Environment(\.locale) private var locale

    var body: some View {
        List(selection: $viewModel.selectedCountry) {
            if viewModel.savedCountries.isEmpty {
                ContentUnavailableView(
                    LocalizationKeys.savedCountriesEmptyTitle,
                    systemImage: "star",
                    description: Text(LocalizationKeys.savedCountriesEmptyDescription)
                )
                .padding(.top, .special)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            } else {
                ForEach(viewModel.savedCountries) { country in
                    SavedCountryRow(
                        country: country,
                        homeCountryCode: viewModel.homeCountryCode,
                        viewModel: viewModel
                    )
                    .listRowInsets(
                        EdgeInsets(top: .xs, leading: .xxl, bottom: .xs, trailing: .xxl)
                    )
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }

                if let hint = viewModel.freeLimitHint(locale: locale) {
                    Text(hint)
                        .font(.caption)
                        .foregroundStyle(.textLight)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, .sm)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            }
        }
        .listStyle(.plain)
        .scrollBounceBehavior(.basedOnSize)
        .scrollContentBackground(.hidden)
        .accessibilityIdentifier("savedCountries.premiumContent")
    }
}

// MARK: - SavedCountryRow

private struct SavedCountryRow: View {
    let country: Country
    let homeCountryCode: String
    let viewModel: SavedCountriesViewModel

    var body: some View {
        NavigationLink(value: country) {
            CountrySummaryCard(
                country: country,
                compatibility: nil,
                isHomeCountry: country.code == homeCountryCode
            )
        }
        .buttonStyle(.plain)
        .navigationLinkIndicatorVisibility(.hidden)
        .accessibilityIdentifier("savedCountry.\(country.code)")
        .appEntityIdentifier(
            EntityIdentifier(for: CountryEntity.self, identifier: country.code)
        )
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                viewModel.removeSavedCountry(code: country.code)
            } label: {
                Image(systemName: "star.slash.fill")
            }
        }
    }
}

// MARK: - SavedCountryDetail

private struct SavedCountryDetail: View {
    @Binding var selectedCountry: Country?
    @Binding var preferredCompactColumn: NavigationSplitViewColumn
    let premiumEntitlement: any PremiumEntitlementProviding
    let travelPreferencesStore: any TravelPreferencesStoring
    let analyticsTracker: any AnalyticsTracker

    var body: some View {
        if let country = selectedCountry {
            CountryDetailView(
                country: country,
                premiumEntitlement: premiumEntitlement,
                travelPreferencesStore: travelPreferencesStore,
                analyticsTracker: analyticsTracker,
                presentation: .adaptiveSplitDetail,
                onClose: closeDetail
            )
            .id(country.code)
        } else {
            ContentUnavailableView(
                LocalizationKeys.savedCountriesTitle,
                systemImage: "star.fill"
            )
        }
    }

    private func closeDetail() {
        selectedCountry = nil
        preferredCompactColumn = .sidebar
    }
}

#if DEBUG
#Preview("Empty") {
    SavedCountriesView(
        premiumEntitlement: PreviewPremiumEntitlement(isPremium: false),
        travelPreferencesStore: PreviewTravelPreferencesStore(),
        homeCountryViewModel: PreviewHomeCountryViewModel(),
        analyticsTracker: NoopAnalyticsTracker()
    )
}

#Preview("Free tier, at the limit") {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Country.self, configurations: configuration)
    let codes = ["IT", "JP", "GB"]
    for code in codes {
        container.mainContext.insert(
            Country(code: code, voltage: "230V", frequency: "50Hz", flagUnicode: "🏳️")
        )
    }

    return SavedCountriesView(
        premiumEntitlement: PreviewPremiumEntitlement(isPremium: false),
        travelPreferencesStore: PreviewTravelPreferencesStore(
            preferences: TravelPreferences(savedCountryCodes: codes)
        ),
        homeCountryViewModel: PreviewHomeCountryViewModel(),
        analyticsTracker: NoopAnalyticsTracker()
    )
    .modelContainer(container)
}

#Preview("Premium") {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Country.self, configurations: configuration)
    let country = Country(code: "IT", voltage: "230V", frequency: "50Hz", flagUnicode: "🇮🇹")
    container.mainContext.insert(country)

    return SavedCountriesView(
        premiumEntitlement: PreviewPremiumEntitlement(isPremium: true),
        travelPreferencesStore: PreviewTravelPreferencesStore(
            preferences: TravelPreferences(savedCountryCodes: [country.code])
        ),
        homeCountryViewModel: PreviewHomeCountryViewModel(),
        analyticsTracker: NoopAnalyticsTracker()
    )
    .modelContainer(container)
}
#endif
