import Foundation

extension UsageAnalytics {
    /// 将最新一页合并进缓存：按稳定 identity upsert，同 key 保留 Token/金额更大者。
    /// 不做「进行中快照折叠」——Agent 多轮上下文 Token 递增，折叠会误删真实计费，造成总额骤降后再被全量同步拉回。
    static func mergeEvents(fresh: [UsageEvent], into cached: [UsageEvent]) -> [UsageEvent] {
        guard !fresh.isEmpty else {
            return sortEventsByNewest(dedupeByIdentity(cached))
        }

        let freshDeduped = dedupeByIdentity(fresh)
        guard !cached.isEmpty else {
            return sortEventsByNewest(freshDeduped)
        }

        return sortEventsByNewest(dedupeByIdentity(cached + freshDeduped))
    }

    private static func dedupeByIdentity(_ events: [UsageEvent]) -> [UsageEvent] {
        var byKey: [String: UsageEvent] = [:]
        for event in events {
            let key = event.identityKey
            if let existing = byKey[key] {
                byKey[key] = preferredEvent(event, existing)
            } else {
                byKey[key] = event
            }
        }
        return Array(byKey.values)
    }

    private static func preferredEvent(_ a: UsageEvent, _ b: UsageEvent) -> UsageEvent {
        if a.totalTokens != b.totalTokens {
            return a.totalTokens > b.totalTokens ? a : b
        }
        let aCents = a.chargedCents ?? -1
        let bCents = b.chargedCents ?? -1
        if aCents != bCents {
            return aCents > bCents ? a : b
        }
        return a
    }

    private static func sortEventsByNewest(_ events: [UsageEvent]) -> [UsageEvent] {
        events.sorted { lhs, rhs in
            let left = lhs.eventDate ?? .distantPast
            let right = rhs.eventDate ?? .distantPast
            if left != right { return left > right }
            return lhs.identityKey > rhs.identityKey
        }
    }
}
