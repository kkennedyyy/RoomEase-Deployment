import SwiftUI

// Determine the stock status.
private func stockStatus(_ quantity: Int) -> String {
    if quantity == 0 {
        return "Out of Stock, Order Now"
    } else if quantity == 1 {
        return "Low Stock, Order More Soon"
    } else {
        return "In Stock"
    }
}

// Color of stock status.
private func stockColor(_ quantity: Int) -> Color {
    if quantity == 0 {
        return .red
    } else if quantity == 1 {
        return .orange
    } else {
        return .green
    }
}

struct InventoryView: View {

    // Access the current user's household.
    @Environment(AppState.self) private var appState

    @State private var itemName = ""
    @State private var itemCategory = "Kitchen"
    @State private var itemQuantity = 1

    // Inventory records retrieved from Supabase.
    @State private var items: [InventoryRecord] = []

    // Track database operations and errors.
    @State private var busy = false
    @State private var error = ""
    
    @FocusState private var isItemNameFocused: Bool
    
    var body: some View {
        List {

            // Adding a new item.
            Section("Add an Item") {
                TextField("Item name", text: $itemName)
                    .focused($isItemNameFocused)
                    .submitLabel(.done)
                    .onSubmit {
                        isItemNameFocused = false
                    }
                Picker("Category", selection: $itemCategory) {
                    Text("Kitchen").tag("Kitchen")
                    Text("Bathroom").tag("Bathroom")
                    Text("Cleaning").tag("Cleaning")
                    Text("Pantry").tag("Pantry")
                }

                Stepper(
                    "Quantity: \(itemQuantity)",
                    value: $itemQuantity,
                    in: 0...999
                )

                Button("Add Item") {
                    Task {
                        await addItem()
                    }
                }
                .disabled(
                    busy ||
                    itemName.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).isEmpty
                )
            }

            // Inventory display list.
            Section("Household Inventory") {
                if items.isEmpty {
                    Text("No items added yet.")
                }

                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 8) {

                        Text(item.name)
                            .font(.headline)

                        Text(item.category)
                            .foregroundColor(.gray)

                        Text(stockStatus(item.quantity))
                            .foregroundColor(
                                stockColor(item.quantity)
                            )

                        // Save quantity changes to Supabase.
                        Stepper(
                            "Quantity: \(item.quantity)",
                            onIncrement: {
                                Task {
                                    await updateQuantity(
                                        item,
                                        to: item.quantity + 1
                                    )
                                }
                            },
                            onDecrement: {
                                Task {
                                    await updateQuantity(
                                        item,
                                        to: item.quantity - 1
                                    )
                                }
                            }
                        )
                        .disabled(busy)
                    }
                    .padding(.vertical, 5)
                }
                .onDelete(perform: deleteItem)
                .deleteDisabled(busy)
            }

            // Display loading status.
            if busy {
                ProgressView()
            }

            // Display database errors.
            if !error.isEmpty {
                Text(error)
                    .foregroundStyle(.red)
            }
        }
        .navigationTitle("RoomEase Inventory Tracker")

        // Retrieve inventory when opening the screen.
        .task(id: appState.household?.id) {
            await loadInventory()
        }

        // Allow users to refresh shared inventory.
        .refreshable {
            await loadInventory()
        }
    }

    // Retrieve inventory from Supabase.
    private func loadInventory() async {
        guard let householdId = appState.household?.id else {
            items = []
            return
        }

        do {
            items = try await InventoryService.fetch(householdId)
            error = ""

        } catch {
            self.error = error.localizedDescription
            print("Inventory loading error:", error)
        }
    }

    // Add a new inventory item to Supabase.
    private func addItem() async {
        guard !busy,
              let householdId = appState.household?.id
        else {
            return
        }

        let name = itemName.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !name.isEmpty else {
            return
        }

        busy = true
        error = ""

        defer { busy = false }

        do {
            let newItem = NewInventory(
                householdId: householdId,
                name: name,
                category: itemCategory,
                quantity: itemQuantity,
                unit: "item",
                minimumQuantity: 1
            )

            // Insert the item into the database.
            try await InventoryService.add(newItem)

            // Clear the form after saving.
            itemName = ""
            itemCategory = "Kitchen"
            itemQuantity = 1
            
            // Dismiss keyboard
            isItemNameFocused = false
            
            // Reload the saved inventory.
            await loadInventory()

        } catch {
            self.error = error.localizedDescription
            print("Inventory insertion error:", error)
        }
    }

    // Update an item's quantity in Supabase.
    private func updateQuantity(
        _ item: InventoryRecord,
        to newQuantity: Int
    ) async {
        guard !busy,
              (0...999).contains(newQuantity)
        else {
            return
        }

        busy = true
        error = ""

        defer { busy = false }

        do {
            // Save the updated quantity.
            try await InventoryService.quantity(
                item,
                newQuantity
            )

            // Retrieve the updated database records.
            await loadInventory()

        } catch {
            self.error = error.localizedDescription
            print("Inventory update error:", error)
        }
    }

    // Delete selected inventory items from Supabase.
    private func deleteItem(at positions: IndexSet) {
        guard !busy else {
            return
        }

        let selectedItems = positions.map {
            items[$0]
        }

        busy = true
        error = ""

        Task {
            defer { busy = false }

            do {
                for item in selectedItems {
                    try await InventoryService.delete(item)
                }

                await loadInventory()

            } catch {
                let message = error.localizedDescription
                await loadInventory()
                self.error = message
                print("Inventory deletion error:", message)
            }
        }
    }
}
