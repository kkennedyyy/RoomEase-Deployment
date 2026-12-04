//
//  ChoreRowView.swift
//  RoomEase
//
//  Created by Mack, Kristen on 12/3/26.
//

import SwiftUI

struct ChoreRowView: View {

    let chore: Chore
    let assigneeName: String
    let canComplete: Bool
    let onComplete: () -> Void
    var onEdit: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {

            // Chore icon
            ZStack {
                Circle()
                    .fill(
                        chore.isCompleted
                        ? Color.green.opacity(0.12)
                        : Color.roomEasePrimary.opacity(0.12)
                    )
                    .frame(width: 44, height: 44)

                Image(systemName: "checklist")
                    .foregroundStyle(
                        chore.isCompleted
                        ? Color.green
                        : Color.roomEasePrimary
                    )
            }

            // Chore information
            VStack(alignment: .leading, spacing: 4) {

                Text(chore.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .strikethrough(chore.isCompleted)
                    .foregroundStyle(
                        chore.isCompleted
                        ? Color.secondary
                        : Color.primary
                    )

                if chore.isCompleted {
                    Text("Completed by \(assigneeName)")
                        .font(.caption)
                        .foregroundStyle(.green)
                } else {
                    Text(
                        "\(chore.dueDate.formatted(date: .abbreviated, time: .shortened)) · \(assigneeName)"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if let onEdit {
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Edit \(chore.title)")
                .padding(.trailing, 8)
            }

            // Completion button
            Button(action: onComplete) {
                Image(
                    systemName: chore.isCompleted
                    ? "checkmark.circle.fill"
                    : "square"
                )
                .font(.title3)
                .foregroundStyle(
                    chore.isCompleted
                    ? Color.green
                    : Color.secondary
                )
            }
            .buttonStyle(.plain)
            .disabled(chore.isCompleted || !canComplete)
            .accessibilityLabel("Complete \(chore.title)")
        }
        .padding(14)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(
            color: .black.opacity(0.04),
            radius: 4,
            x: 0,
            y: 2
        )
    }
}
