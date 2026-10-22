import Foundation

enum SeedReason: String, Codable, Sendable {
    case starter, session, dailyBonus, purchaseDecor, purchaseAccessory, refund
}

/// The seeds rules (§7.2–7.4). Pure functions, so they're easy to test.
enum SeedRules {
    /// New users start with 5 seeds so they can place something right away.
    static let starterSeeds = 5

    /// 1 seed per 3 minutes completed, rounded up (3→1, 5→2, 10→4, 15→5, 20→7).
    static func seeds(completedSeconds: Int) -> Int {
        let minutes = completedSeconds / 60
        return minutes <= 0 ? 0 : Int((Double(minutes) / 3).rounded(.up))
    }

    /// A session counts when at least half its length was completed.
    static func counts(completedSeconds: Int, minutes: Int) -> Bool {
        Double(completedSeconds) >= Double(minutes * 60) / 2
    }

    /// Long-pressing a placed item refunds half its price, rounded down.
    static func refund(for kind: DecorKind) -> Int { kind.price / 2 }

    static let maxDecorations = 30
}

/// An append-only list of transactions; the balance is the sum.
struct SeedLedger: Sendable {
    private(set) var transactions: [(amount: Int, reason: SeedReason, date: Date)] = []

    var balance: Int { transactions.reduce(0) { $0 + $1.amount } }

    /// Appends a credit.
    mutating func earn(_ amount: Int, _ reason: SeedReason, date: Date = .now) {
        guard amount > 0 else { return }
        transactions.append((amount, reason, date))
    }

    /// Appends a debit if the balance allows it. No negative balances.
    @discardableResult
    mutating func spend(_ amount: Int, _ reason: SeedReason, date: Date = .now) -> Bool {
        guard amount >= 0, amount <= balance else { return false }
        if amount > 0 { transactions.append((-amount, reason, date)) }
        return true
    }
}
