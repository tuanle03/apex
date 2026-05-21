import Foundation

enum CountryFlags {

    static func flag(for country: String) -> String {
        table[country] ?? "🏁"
    }

    private static let table: [String: String] = [
        "Australia": "🇦🇺", "Austria": "🇦🇹", "Azerbaijan": "🇦🇿",
        "Bahrain": "🇧🇭", "Belgium": "🇧🇪", "Brazil": "🇧🇷",
        "Canada": "🇨🇦", "China": "🇨🇳", "France": "🇫🇷",
        "Germany": "🇩🇪", "Hungary": "🇭🇺", "Italy": "🇮🇹",
        "Japan": "🇯🇵", "Mexico": "🇲🇽", "Monaco": "🇲🇨",
        "Netherlands": "🇳🇱", "Portugal": "🇵🇹", "Qatar": "🇶🇦",
        "Russia": "🇷🇺", "Saudi Arabia": "🇸🇦", "Singapore": "🇸🇬",
        "Spain": "🇪🇸", "Turkey": "🇹🇷", "UAE": "🇦🇪",
        "United Arab Emirates": "🇦🇪", "UK": "🇬🇧",
        "United Kingdom": "🇬🇧", "United States": "🇺🇸", "USA": "🇺🇸"
    ]
}
