import Foundation

/// Where the app finds your Supabase project.
/// Both values are designed to live inside apps: the publishable key only allows what
/// the Row Level Security rules allow. Never put the secret (service-role) key here.
enum Config {
    static let supabaseURL = URL(string: "https://lboxqzzbpueucgvrqgez.supabase.co")!
    static let supabasePublishableKey = "sb_publishable_TGQwp63ZDY-4Cspiz28a0w_DwxE3aFT"
}
