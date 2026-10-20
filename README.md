# RoomEase

RoomEase is an iOS app being developed to help roommates manage
their shared household, including chores, inventory, and calendar
events.

The current version displays a SwiftUI welcome screen.
Household features and Supabase integration are planned.

## External Requirements

- macOS
- Xcode
- An iOS Simulator runtime compatible with the project's iOS deployment target.
- GitHub Desktop for the Git workflow described below.

## Setup

1. Sign into GitHub Desktop using your GitHub account.
2. Select File > Clone Repository > URL.
3. Enter https://github.com/SCCapstone/Databaes.git.
4. Choose a local folder and click Clone.
5. Open RoomEase/RoomEase.xcodeproj from the cloned repository.

The current starter app does not require database configuration,
Supabase credentials, or additional packages.

## Building and Running

1. Open RoomEase/RoomEase.xcodeproj in Xcode.
2. Select the RoomEase scheme.
3. Select an iPhone iOS simulator as the run destination.
4. Select Product > Build, or press Command+B, to compile.
5. Select Product > Run, or press Command+R, to launch.

The simulator should display the RoomEase welcome message and icon.

## Deployment

The app currently runs locally in the iOS Simulator.

TestFlight distribution is planned but has not been configured.
Release, signing, and distribution instructions will be added
when that workflow is implemented.

## Testing

Automated tests have not been added yet.

To manually check the current app:

1. Build and run it in an iPhone simulator.
2. Confirm it launches without crashing.
3. Confirm the welcome message and icon appear.

Testing tools and commands will be documented when automated
tests are added. TestFlight will be used for beta distribution
and feedback; it does not replace automated tests.

## Coding Style

Proposed conventions for team review:

- Follow the Swift API Design Guidelines:
  https://www.swift.org/documentation/api-design-guidelines/
- Use UpperCamelCase for type names.
- Use lowerCamelCase for function and property names.
- Use four spaces for indentation.
- Use descriptive names.

## Working with Branches

- main contains the team's shared code.
- Each team member works on their own branch.
- Commit related changes with a descriptive message.
- Build and run the app before pushing code changes.
- Push your branch and open a pull request into main.
- Review and resolve conflicts before merging.

Before starting new work, fetch updates and incorporate the
latest main changes into your working branch.

## Authors

- Brice Odom - BJODOM@email.sc.edu
- Kennedy Poag - KPOAG@email.sc.edu
- Kristen Mack - KAM45@email.sc.edu
- Lauren Gladney — LGLADNEY@email.sc.edu
- Mackenzie Hughes - MMHUGHES@email.sc.edu