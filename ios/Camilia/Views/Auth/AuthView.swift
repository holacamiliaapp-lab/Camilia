import SwiftUI

struct AuthView: View {
    @EnvironmentObject var authService: AuthService
    @State private var isSignUp = false
    @State private var email = ""
    @State private var password = ""
    @State private var displayName = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                VStack(spacing: 12) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(AppTheme.primary)

                    Text("Camilia")
                        .font(.largeTitle.bold())
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("Cuando quieres azúcar, Camilia sabe qué hacer.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding(.top, 48)

                VStack(spacing: 16) {
                    if isSignUp {
                        TextField("Tu nombre", text: $displayName)
                            .textFieldStyle(AuthTextFieldStyle())
                    }

                    TextField("Email", text: $email)
                        .textFieldStyle(AuthTextFieldStyle())
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)

                    SecureField("Contraseña", text: $password)
                        .textFieldStyle(AuthTextFieldStyle())
                        .textContentType(isSignUp ? .newPassword : .password)

                    if let error = authService.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    Button {
                        Task {
                            if isSignUp {
                                await authService.signUp(email: email, password: password, displayName: displayName)
                            } else {
                                await authService.signIn(email: email, password: password)
                            }
                        }
                    } label: {
                        Text(isSignUp ? "Crear cuenta" : "Iniciar sesión")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppTheme.primary)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button(isSignUp ? "¿Ya tienes cuenta? Inicia sesión" : "¿No tienes cuenta? Regístrate") {
                        isSignUp.toggle()
                    }
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.primary)
                }
                .padding(.horizontal, AppTheme.padding)

                Text("Camilia no sustituye consejo médico o nutricional profesional.")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
        .background(AppTheme.background.ignoresSafeArea())
    }
}

struct AuthTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding()
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.primaryLight, lineWidth: 1))
    }
}
