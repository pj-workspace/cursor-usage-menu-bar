import Foundation

/// 模型计费规则，来源：https://cursor.com/docs/models-and-pricing
enum ModelPricingCatalog {
    static let docsURL = URL(string: "https://cursor.com/docs/models-and-pricing")!

    enum Pool: String, Sendable {
        case firstParty
        case api

        func label(language: ResolvedLanguage) -> String {
            switch self {
            case .firstParty:
                return L10n.string(.poolFirstPartyLabel, language: language)
            case .api:
                return L10n.string(.poolApiLabel, language: language)
            }
        }

        func summary(language: ResolvedLanguage) -> String {
            switch self {
            case .firstParty:
                return L10n.string(.poolFirstPartySummary, language: language)
            case .api:
                return L10n.string(.poolApiSummary, language: language)
            }
        }

        var label: String {
            label(language: LocalizationManager.resolvedLanguage())
        }

        var summary: String {
            summary(language: LocalizationManager.resolvedLanguage())
        }
    }

    struct Rule: Sendable {
        let displayName: String
        let provider: String?
        let pool: Pool
        let inputPerMillion: Double?
        let cacheWritePerMillion: Double?
        let cacheReadPerMillion: Double?
        let outputPerMillion: Double?
        let notes: String?
        /// 无独立 Fast 条目时，将标准价乘以此系数（GPT-5.x 多为 2）。nil 表示不能自动套 Fast。
        let fastModeMultiplier: Double?
        let isFastVariant: Bool

        init(
            displayName: String,
            provider: String?,
            pool: Pool,
            inputPerMillion: Double?,
            cacheWritePerMillion: Double?,
            cacheReadPerMillion: Double?,
            outputPerMillion: Double?,
            notes: String?,
            fastModeMultiplier: Double? = nil,
            isFastVariant: Bool = false
        ) {
            self.displayName = displayName
            self.provider = provider
            self.pool = pool
            self.inputPerMillion = inputPerMillion
            self.cacheWritePerMillion = cacheWritePerMillion
            self.cacheReadPerMillion = cacheReadPerMillion
            self.outputPerMillion = outputPerMillion
            self.notes = notes
            self.fastModeMultiplier = fastModeMultiplier
            self.isFastVariant = isFastVariant
        }

        func applying(_ version: PricingVersion) -> Rule {
            Rule(
                displayName: displayName,
                provider: provider,
                pool: pool,
                inputPerMillion: version.inputPerMillion,
                cacheWritePerMillion: version.cacheWritePerMillion,
                cacheReadPerMillion: version.cacheReadPerMillion,
                outputPerMillion: version.outputPerMillion,
                notes: version.notes ?? notes,
                fastModeMultiplier: fastModeMultiplier,
                isFastVariant: isFastVariant
            )
        }

        func applyingFastModeIfNeeded(_ isFast: Bool) -> Rule {
            guard isFast, !isFastVariant, let multiplier = fastModeMultiplier, multiplier != 1 else {
                return self
            }
            func scaled(_ value: Double?) -> Double? {
                value.map { $0 * multiplier }
            }
            return Rule(
                displayName: "\(displayName) (Fast)",
                provider: provider,
                pool: pool,
                inputPerMillion: scaled(inputPerMillion),
                cacheWritePerMillion: scaled(cacheWritePerMillion),
                cacheReadPerMillion: scaled(cacheReadPerMillion),
                outputPerMillion: scaled(outputPerMillion),
                notes: [notes, String(format: "Fast 模式单价 ×%g", multiplier)]
                    .compactMap { $0 }
                    .joined(separator: " "),
                fastModeMultiplier: nil,
                isFastVariant: true
            )
        }

        func formattedRate(_ value: Double?) -> String {
            guard let value else { return "—" }
            if value < 1 {
                return String(format: "$%.3f / 1M", value)
            }
            return String(format: "$%.2f / 1M", value)
        }

        var rateLines: [String] {
            rateLines(language: LocalizationManager.resolvedLanguage())
        }

        func rateLines(language: ResolvedLanguage) -> [String] {
            var lines: [String] = []
            if pool == .firstParty, displayName == "Auto" {
                lines.append(
                    "\(L10n.string(.rateInputCacheWrite, language: language))：\(formattedRate(inputPerMillion))"
                )
            } else {
                lines.append("\(L10n.string(.rateInput, language: language))：\(formattedRate(inputPerMillion))")
                if cacheWritePerMillion != nil {
                    lines.append(
                        "\(L10n.string(.rateCacheWrite, language: language))：\(formattedRate(cacheWritePerMillion))"
                    )
                }
            }
            lines.append("\(L10n.string(.rateCacheRead, language: language))：\(formattedRate(cacheReadPerMillion))")
            lines.append("\(L10n.string(.rateOutput, language: language))：\(formattedRate(outputPerMillion))")
            return lines
        }

        private func localizedComponentLabel(_ key: L10n.Key, language: ResolvedLanguage) -> String {
            L10n.string(key, language: language)
        }

        func estimateCost(from tokenUsage: UsageEvent.TokenUsage, language: ResolvedLanguage) -> TokenCostEstimate? {
            var components: [TokenCostEstimate.Component] = []

            if let input = tokenUsage.inputTokens, input > 0, let rate = inputPerMillion {
                components.append(
                    .init(
                        label: localizedComponentLabel(.rateInput, language: language),
                        tokenCount: input,
                        ratePerMillion: rate
                    )
                )
            }

            if let output = tokenUsage.outputTokens, output > 0, let rate = outputPerMillion {
                components.append(
                    .init(
                        label: localizedComponentLabel(.rateOutput, language: language),
                        tokenCount: output,
                        ratePerMillion: rate
                    )
                )
            }

            if let cacheRead = tokenUsage.cacheReadTokens, cacheRead > 0, let rate = cacheReadPerMillion {
                components.append(
                    .init(
                        label: localizedComponentLabel(.rateCacheRead, language: language),
                        tokenCount: cacheRead,
                        ratePerMillion: rate
                    )
                )
            }

            if let cacheWrite = tokenUsage.cacheWriteTokens, cacheWrite > 0 {
                let rate: Double?
                if pool == .firstParty, displayName == "Auto" {
                    rate = inputPerMillion
                } else if let cacheWritePerMillion {
                    rate = cacheWritePerMillion
                } else if let inputPerMillion {
                    rate = inputPerMillion * 1.25
                } else {
                    rate = nil
                }
                if let rate {
                    components.append(
                        .init(
                            label: localizedComponentLabel(.rateCacheWrite, language: language),
                            tokenCount: cacheWrite,
                            ratePerMillion: rate
                        )
                    )
                }
            }

            guard !components.isEmpty else { return nil }
            let total = components.map(\.costDollars).reduce(0, +)
            return TokenCostEstimate(components: components, totalDollars: total)
        }

        func estimateCost(from tokenUsage: UsageEvent.TokenUsage) -> TokenCostEstimate? {
            estimateCost(from: tokenUsage, language: LocalizationManager.resolvedLanguage())
        }
    }

    struct TokenCostEstimate: Sendable {
        struct Component: Sendable, Identifiable {
            let id: String
            let label: String
            let tokenCount: Int
            let ratePerMillion: Double
            let costDollars: Double

            init(label: String, tokenCount: Int, ratePerMillion: Double) {
                self.id = label
                self.label = label
                self.tokenCount = tokenCount
                self.ratePerMillion = ratePerMillion
                self.costDollars = Double(tokenCount) / 1_000_000.0 * ratePerMillion
            }

            var formulaText: String {
                let tokens = UsageEvent.formatTokenCount(tokenCount)
                let rate = TokenCostEstimate.formatRate(ratePerMillion)
                let cost = TokenCostEstimate.formatDollars(costDollars)
                return "\(tokens) × \(rate) = \(cost)"
            }
        }

        let components: [Component]
        let totalDollars: Double

        var formattedTotal: String { Self.formatDollars(totalDollars) }

        static func formatRate(_ value: Double) -> String {
            if value < 1 { return String(format: "$%.3f/M", value) }
            return String(format: "$%.2f/M", value)
        }

        static func formatDollars(_ value: Double) -> String {
            if value < 0.01 { return String(format: "$%.4f", value) }
            return String(format: "$%.2f", value)
        }
    }

    struct PricingVersion: Sendable {
        let effectiveFrom: Date
        let inputPerMillion: Double?
        let cacheWritePerMillion: Double?
        let cacheReadPerMillion: Double?
        let outputPerMillion: Double?
        let notes: String?
    }

    static func estimatedCost(
        for model: String?,
        tokenUsage: UsageEvent.TokenUsage?,
        at date: Date? = nil
    ) -> TokenCostEstimate? {
        guard let tokenUsage else { return nil }
        return rule(for: model, at: date).estimateCost(from: tokenUsage)
    }

    static func rule(for model: String?) -> Rule {
        rule(for: model, at: Date())
    }

    static func rule(for model: String?, at date: Date?) -> Rule {
        guard let model, !model.isEmpty else { return unknownRule(for: "未知模型") }

        let lookupDate = date ?? Date()
        let (baseRule, canonicalSlug, isFast) = resolveBaseRule(for: model)
        let versioned = applyVersionSchedule(to: baseRule, canonicalSlug: canonicalSlug, at: lookupDate)
        return versioned.applyingFastModeIfNeeded(isFast)
    }

    private static func resolveBaseRule(for model: String) -> (Rule, String?, Bool) {
        let (base, isFast) = pricingKey(for: model)
        let lookupKeys = isFast ? ["\(base)-fast", base] : [base]

        for key in lookupKeys {
            if let match = exactEntry(for: key) {
                return (match.rule, match.slug, isFast && !match.rule.isFastVariant)
            }
        }

        if let match = longestPrefixEntry(for: base) {
            return (match.rule, match.slug, isFast && !match.rule.isFastVariant)
        }

        return (unknownRule(for: model), nil, false)
    }

    private static func exactEntry(for key: String) -> (rule: Rule, slug: String)? {
        for entry in entries {
            for slug in entry.slugs {
                if normalizeIdentity(slug) == key {
                    return (entry.rule, key)
                }
            }
        }
        return nil
    }

    private static func longestPrefixEntry(for base: String) -> (rule: Rule, slug: String)? {
        var best: (rule: Rule, slug: String, length: Int)?
        for entry in entries {
            for slug in entry.slugs {
                let (normalizedSlug, slugIsFast) = pricingKey(for: slug)
                guard !slugIsFast, !normalizedSlug.isEmpty else { continue }
                let matched = base == normalizedSlug
                    || base.hasPrefix(normalizedSlug + "-")
                    || normalizedSlug.hasPrefix(base + "-")
                guard matched else { continue }
                if best == nil || normalizedSlug.count > best!.length {
                    best = (entry.rule, normalizedSlug, normalizedSlug.count)
                }
            }
        }
        return best.map { ($0.rule, $0.slug) }
    }

    private static func applyVersionSchedule(to rule: Rule, canonicalSlug: String?, at date: Date) -> Rule {
        guard let canonicalSlug,
              let versions = versionSchedules[canonicalSlug],
              !versions.isEmpty
        else {
            return rule
        }

        let version = versions.last(where: { $0.effectiveFrom <= date }) ?? versions[0]
        return rule.applying(version)
    }

    static func billingContext(for event: UsageEvent) -> String? {
        billingContext(for: event, language: LocalizationManager.resolvedLanguage())
    }

    static func billingContext(for event: UsageEvent, language: ResolvedLanguage) -> String? {
        guard let kind = event.kind else { return nil }
        switch kind {
        case "USAGE_EVENT_KIND_INCLUDED_IN_PRO_PLUS":
            return L10n.string(.billingContextProPlus, language: language)
        case "USAGE_EVENT_KIND_INCLUDED_IN_PRO":
            return L10n.string(.billingContextPro, language: language)
        case "USAGE_EVENT_KIND_INCLUDED_IN_BUSINESS":
            return L10n.string(.billingContextBusiness, language: language)
        case "USAGE_EVENT_KIND_USAGE_BASED":
            return L10n.string(.billingContextUsageBased, language: language)
        case "USAGE_EVENT_KIND_FREE":
            return L10n.string(.billingContextFree, language: language)
        default:
            return nil
        }
    }

    private static func unknownRule(for model: String) -> Rule {
        let language = LocalizationManager.resolvedLanguage()
        return Rule(
            displayName: model,
            provider: nil,
            pool: .api,
            inputPerMillion: nil,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: nil,
            outputPerMillion: nil,
            notes: L10n.string(.unknownModelNotes, language: language)
        )
    }

    /// 去掉 cursor- 前缀与 thinking/effort，保留是否 Fast。
    static func pricingKey(for model: String) -> (base: String, isFast: Bool) {
        var slug = model.lowercased()
            .replacingOccurrences(of: "_", with: "-")
            .replacingOccurrences(of: " ", with: "-")
        if slug.hasPrefix("cursor-") {
            slug = String(slug.dropFirst("cursor-".count))
        }

        let isFast = slug.contains("-fast")
        slug = slug.replacingOccurrences(of: "-fast", with: "")

        let effortSuffixes = [
            "-thinking-high",
            "-thinking-medium",
            "-thinking-low",
            "-thinking",
            "-xhigh",
            "-high",
            "-medium",
            "-low",
            "-max",
        ]
        var changed = true
        while changed {
            changed = false
            for suffix in effortSuffixes where slug.hasSuffix(suffix) {
                slug = String(slug.dropLast(suffix.count))
                changed = true
                break
            }
        }

        while slug.contains("--") {
            slug = slug.replacingOccurrences(of: "--", with: "-")
        }
        if slug.hasSuffix("-") {
            slug = String(slug.dropLast())
        }
        return (slug, isFast)
    }

    private static func normalizeIdentity(_ model: String) -> String {
        let key = pricingKey(for: model)
        return key.isFast ? "\(key.base)-fast" : key.base
    }
}
