import SwiftUI

/// Owner management of care periods — the date ranges needing coverage.
struct CarePeriodsView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: DogDetailViewModel
    @State private var editingPeriod: CarePeriod?
    @State private var showNewPeriod = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: PawTheme.spacing) {
                    if viewModel.periods.isEmpty {
                        EmptyStateView(
                            icon: "calendar.badge.plus",
                            title: "No care periods yet",
                            message: "Add the dates you'll be away so your circle knows when \(viewModel.dog.name) needs looking after."
                        )
                    }

                    ForEach(viewModel.periods) { period in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(period.displayTitle)
                                    .font(.headline)
                                    .fontDesign(.rounded)
                                Text(PawFormat.range(period.startDate, period.endDate))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Menu {
                                Button("Edit") { editingPeriod = period }
                                Button("Delete", role: .destructive) {
                                    Task { await viewModel.deletePeriod(period) }
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                                    .font(.title3)
                            }
                            .accessibilityLabel("Options for \(period.displayTitle)")
                        }
                        .pawCard()
                    }

                    Button {
                        showNewPeriod = true
                    } label: {
                        Label("Add care period", systemImage: "plus")
                    }
                    .buttonStyle(PawPrimaryButtonStyle())
                }
                .padding(.horizontal, PawTheme.spacing)
                .padding(.vertical, PawTheme.spacing)
            }
            .background(PawTheme.background)
            .navigationTitle("Care periods")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showNewPeriod) {
                PeriodEditorSheet(viewModel: viewModel, period: nil)
            }
            .sheet(item: $editingPeriod) { period in
                PeriodEditorSheet(viewModel: viewModel, period: period)
            }
        }
    }
}

/// Add or edit a single care period.
private struct PeriodEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DogDetailViewModel
    let period: CarePeriod?

    @State private var title: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var isSaving = false

    init(viewModel: DogDetailViewModel, period: CarePeriod?) {
        self.viewModel = viewModel
        self.period = period
        _title = State(initialValue: period?.title ?? "")
        _startDate = State(initialValue: period?.startDate ?? Calendar.current.startOfDay(for: .now))
        _endDate = State(initialValue: period?.endDate ?? Calendar.current.startOfDay(for: .now))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title (e.g. Overseas trip)", text: $title)
                }
                Section("Dates needing cover") {
                    DatePicker("From", selection: $startDate, displayedComponents: .date)
                    DatePicker("Until", selection: $endDate, in: startDate..., displayedComponents: .date)
                }
            }
            .navigationTitle(period == nil ? "Add care period" : "Edit care period")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        isSaving = true
                        Task {
                            if await viewModel.savePeriod(id: period?.id, title: title, start: startDate, end: endDate) {
                                dismiss()
                            }
                            isSaving = false
                        }
                    }
                    .disabled(isSaving || endDate < startDate)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
