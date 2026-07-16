import SwiftUI

/// A helper offers a date range — "I can look after Biscuit from the 7th to the 17th."
struct OfferDatesView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: DogDetailViewModel

    @State private var startDate: Date
    @State private var endDate: Date
    @State private var selectedPeriodId: String?
    @State private var isSubmitting = false

    init(viewModel: DogDetailViewModel) {
        self.viewModel = viewModel
        let defaultStart = viewModel.periods.first.map { max($0.startDate, Calendar.current.startOfDay(for: .now)) }
            ?? Calendar.current.startOfDay(for: .now)
        _startDate = State(initialValue: defaultStart)
        _endDate = State(initialValue: defaultStart)
        _selectedPeriodId = State(initialValue: viewModel.periods.first?.id)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Offer the dates you can look after \(viewModel.dog.name). The owner confirms each offer.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                }

                if !viewModel.periods.isEmpty {
                    Section("Which care period?") {
                        Picker("Care period", selection: $selectedPeriodId) {
                            ForEach(viewModel.periods) { period in
                                Text("\(period.displayTitle) · \(PawFormat.range(period.startDate, period.endDate))")
                                    .tag(Optional(period.id))
                            }
                            Text("Just these dates").tag(String?.none)
                        }
                        .pickerStyle(.menu)
                    }
                }

                Section("I can help") {
                    DatePicker("From", selection: $startDate, displayedComponents: .date)
                    DatePicker("Until", selection: $endDate, in: startDate..., displayedComponents: .date)
                }

                if let error = viewModel.errorMessage {
                    Section {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(PawTheme.uncovered)
                    }
                }
            }
            .navigationTitle("Offer dates")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Offer") {
                        isSubmitting = true
                        Task {
                            if await viewModel.submitOffer(start: startDate, end: endDate, periodId: selectedPeriodId) {
                                dismiss()
                            }
                            isSubmitting = false
                        }
                    }
                    .disabled(isSubmitting || endDate < startDate)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
