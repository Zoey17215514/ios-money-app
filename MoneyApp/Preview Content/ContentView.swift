import SwiftUI
import SwiftData

// One record of money coming in or going out
@Model
final class MoneyEntry {
    var amount: Double
    var category: String
    var note: String
    var isIncome: Bool
    var date: Date

    init(amount: Double, category: String, note: String, isIncome: Bool, date: Date = .now) {
        self.amount = amount
        self.category = category
        self.note = note
        self.isIncome = isIncome
        self.date = date
    }
}

struct ContentView: View {
    var body: some View {
        HomeView()
            .modelContainer(for: MoneyEntry.self)   // saves data on the phone
    }
}

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \MoneyEntry.date, order: .reverse) private var entries: [MoneyEntry]
    @State private var showingAdd = false

    private var balance: Double {
        entries.reduce(0) { $0 + ($1.isIncome ? $1.amount : -$1.amount) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Balance") {
                    Text(balance, format: .currency(code: "MYR"))
                        .font(.largeTitle.bold())
                }

                Section("Transactions") {
                    if entries.isEmpty {
                        Text("Nothing yet. Tap + to add one.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(entries) { entry in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(entry.category)
                                if !entry.note.isEmpty {
                                    Text(entry.note)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Text(entry.date, format: .dateTime.day().month().year())
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(entry.amount, format: .currency(code: "MYR"))
                                .foregroundStyle(entry.isIncome ? .green : .red)
                        }
                    }
                    .onDelete { offsets in
                        for index in offsets {
                            context.delete(entries[index])
                        }
                    }
                }
            }
            .navigationTitle("My Money")
            .toolbar {
                Button {
                    showingAdd = true
                } label: {
                    Image(systemName: "plus")
                }
            }
            .sheet(isPresented: $showingAdd) {
                AddEntryView()
            }
        }
    }
}

struct AddEntryView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var isIncome = false
    @State private var amount: Double?
    @State private var category = "Food"
    @State private var note = ""

    private var categories: [String] {
        isIncome ? ["Salary", "Allowance", "Other"]
                 : ["Food", "Transport", "Shopping", "Bills", "Other"]
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Type", selection: $isIncome) {
                    Text("Expense").tag(false)
                    Text("Income").tag(true)
                }
                .pickerStyle(.segmented)
                .onChange(of: isIncome) {
                    category = categories[0]
                }

                TextField("Amount (RM)", value: $amount, format: .number)
                    .keyboardType(.decimalPad)

                Picker("Category", selection: $category) {
                    ForEach(categories, id: \.self) { Text($0) }
                }

                TextField("Note (optional)", text: $note)
            }
            .navigationTitle("Add")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let amount else { return }
                        context.insert(MoneyEntry(amount: amount, category: category,
                                                  note: note, isIncome: isIncome))
                        dismiss()
                    }
                    .disabled((amount ?? 0) <= 0)
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
