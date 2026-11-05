import Foundation

public actor RateLimiter {
    private let minimumInterval: TimeInterval
    private var lastRequestTime: Date = .distantPast
    private var backoffUntil: Date = .distantPast

    public init(minimumInterval: TimeInterval = 0.2) {
        self.minimumInterval = minimumInterval
    }

    public func waitIfNeeded() async {
        let now = Date()
        
        // Check if backed off due to 429
        if backoffUntil > now {
            let sleepTime = backoffUntil.timeIntervalSince(now)
            try? await Task.sleep(nanoseconds: UInt64(sleepTime * 1_000_000_000))
        }

        let timeSinceLast = Date().timeIntervalSince(lastRequestTime)
        if timeSinceLast < minimumInterval {
            let delay = minimumInterval - timeSinceLast
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
        }

        lastRequestTime = Date()
    }

    public func recordRateLimitHit(retryAfter: TimeInterval?) {
        let penalty = retryAfter ?? 2.5
        backoffUntil = Date().addingTimeInterval(penalty)
    }

    public func reset() {
        lastRequestTime = .distantPast
        backoffUntil = .distantPast
    }
}
