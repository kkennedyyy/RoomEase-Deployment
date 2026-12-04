# 🏠 RoomEase 

## Project Overview

RoomEase is an iOS application designed to simplify shared household management by providing roommates with a centralized platform for organizing household responsibilities, managing shared resources, and improving communication.

RoomEase aims to reduce common roommate conflicts by making household responsibilities and shared information more transparent and accessible.

## Proof of Concept — v0.1

The Proof of Concept establishes the core application architecture and demonstrates end-to-end communication between the iOS application and the Supabase backend.

### Core Functionality

- User authentication and account management
- Household creation and invitation-based joining
- Household-specific data management
- Shared chore creation and completion
- Shared inventory management
- Inventory stock monitoring
- Persistent database storage
- Household hub and invitation code access

### Future Functionality

- Shared expense tracking
- Expense splitting and balance calculation
- Shared household calendar
- Household announcements
- Conflict resolution
- Roommate accountability and leaderboard features

## Technology Stack

| Technology | Purpose |
|---|---|
| Swift | Application programming language |
| SwiftUI | Native iOS user interface |
| Supabase | Backend services and database integration |
| PostgreSQL | Relational database management |
| Supabase Authentication | User authentication |
| Xcode | Application development, debugging, and building |
| TestFlight | Beta application distribution and testing |
| GitHub | Version control and project management |
| Figma | User interface design and prototyping |

## Application Architecture

RoomEase uses SwiftUI views, data models, application state management, and service components to communicate with Supabase. Household-specific information is stored in a PostgreSQL database and retrieved through the Supabase Swift SDK.

## Testing the Application

The Proof of Concept is distributed through Apple TestFlight.

Refer to the v0.1 GitHub Release for installation instructions, demonstration accounts, testing procedures, and known limitations.

## Project Status

RoomEase is currently in the Proof of Concept development stage. The current release focuses on establishing the application's core infrastructure and demonstrating functional household management workflows.

Additional features will be implemented during subsequent development milestones.
