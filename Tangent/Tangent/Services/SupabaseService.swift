import Foundation
import Supabase

/// The app's one connection to Supabase, plus anonymous sign-in.
///
/// "Anonymous" means there's no login screen: the first time the app opens, Supabase creates
/// a user for this phone. The SDK saves that session in the iPhone's Keychain (its secure
/// password storage), so every later launch reuses the same user.
enum SupabaseService {
    static let client = SupabaseClient(
        supabaseURL: Config.supabaseURL,
        supabaseKey: Config.supabasePublishableKey,
        options: SupabaseClientOptions(
            auth: .init(emitLocalSessionAsInitialSession: true)
        )
    )

    /// The signed-in user's id. Signs in anonymously the first time only.
    static func userID() async throws -> UUID {
        if let session = try? await client.auth.session {
            return session.user.id          // already signed in: reuse that user
        }
        let session = try await client.auth.signInAnonymously()
        return session.user.id
    }
}
