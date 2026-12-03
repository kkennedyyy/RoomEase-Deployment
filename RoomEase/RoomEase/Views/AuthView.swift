//
//  AuthView.swift
//  RoomEase
//
//  Sign-in and account creation.
//  After successful sign-in, AppState sees the new session->
//
//  Created by Odom, Brice on 12/2/26.
//

import SwiftUI
import Supabase

struct AuthView: View {
    private enum Mode: String, CaseIterable {
        case signIn = "Sign In"
        case signUp = "Create Account"
    }

    @State private var mode: Mode = .signIn
    @State private var fullName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var isWorking = false
    @State private var errorMessage: String?
    @State private var infoMessage: String?

    private var trimmedEmail: String {
        email.trimmingCharacters(in: .whitespaces).lowercased()
    }

    /// Checks the fields before sending them to Supabase.
    /// Returns a message to show, or nil when everything is valid.
    private var validationMessage: String? {
        if mode == .signUp && fullName.trimmingCharacters(in: .whitespaces).isEmpty {
            return "Enter your name."
        }
        if trimmedEmail.isEmpty {
            return "Enter your email address."
        }
        if trimmedEmail.range(of: #"^[^@\s]+@[^@\s]+\.[^@\s]+$"#, options: .regularExpression) == nil {
            return "Enter a valid email address."
        }
        if password.count < 8 {
            return "Your password must be at least 8 characters."
        }
        return nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "house.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(Color.roomEasePrimary)
                        Text("RoomEase")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("Making shared living easier, one task at a time.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .listRowBackground(Color.clear)
                }

                Section {
                    Picker("Mode", selection: $mode) {
                        ForEach(Mode.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                }

                Section {
                    if mode == .signUp {
                        TextField("Name", text: $fullName)
                            .textContentType(.name)
                    }
                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Password", text: $password)
                        .textContentType(mode == .signUp ? .newPassword : .password)
                }

                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(Color.roomEaseError)
                    }
                }

                if let infoMessage {
                    Section {
                        Label(infoMessage, systemImage: "envelope")
                            .foregroundStyle(Color.roomEaseSuccess)
                    }
                }

                Section {
                    Button {
                        Task { await submit() }
                    } label: {
                        HStack {
                            Spacer()
                            if isWorking {
                                ProgressView()
                            } else {
                                Text(mode.rawValue).fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(isWorking)

                    if mode == .signIn {
                        Button("Forgot password?") {
                            Task { await resetPassword() }
                        }
                        .font(.footnote)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .onChange(of: mode) {
                errorMessage = nil
                infoMessage = nil
            }
        }
    }

    private func submit() async {
        errorMessage = nil
        infoMessage = nil
        if let validationMessage {
            errorMessage = validationMessage
            return
        }

        isWorking = true
        defer { isWorking = false }

        do {
            switch mode {
            case .signIn:
                _ = try await supabase.auth.signIn(email: trimmedEmail, password: password)
            case .signUp:
                let response = try await supabase.auth.signUp(
                    email: trimmedEmail,
                    password: password,
                    data: ["full_name": .string(fullName.trimmingCharacters(in: .whitespaces))]
                )
                if response.session == nil {
                    infoMessage = "Check your email to confirm your account, then sign in."
                }
            }
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
    }

    private func resetPassword() async {
        errorMessage = nil
        infoMessage = nil
        guard !trimmedEmail.isEmpty else {
            errorMessage = "Enter your email address first."
            return
        }
        do {
            try await supabase.auth.resetPasswordForEmail(trimmedEmail)
            infoMessage = "If that email has an account, a reset link is on its way."
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
    }

    private func friendlyMessage(for error: Error) -> String {
        let text = error.localizedDescription
        if text.localizedCaseInsensitiveContains("invalid login") {
            return "Incorrect email or password."
        }
        if text.localizedCaseInsensitiveContains("already registered") {
            return "An account with that email already exists. Try signing in."
        }
        return text
    }
}

#Preview {
    AuthView()
}
