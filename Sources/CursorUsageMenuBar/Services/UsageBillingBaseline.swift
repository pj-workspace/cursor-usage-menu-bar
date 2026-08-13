import Foundation

extension UsageAnalytics {
    /// 双用量池：API 按 apiPercentUsed × limit 计算；Auto+Composer 按第一方模型花费汇总
    static func resolveUsagePools(
        summary: UsageSummary?,
        period: PeriodUsageResponse?,
        aggregated: AggregatedUsageResponse? = nil
    ) -> [UsagePoolMetrics] {
        let plan = summary?.billingPlan
        let periodPlan = period?.planUsage
        let autoBucketModels = period?.autoBucketModels

        let apiPercent = plan?.apiPercentUsed ?? periodPlan?.apiPercentUsed
        let autoPercent = plan?.autoPercentUsed ?? periodPlan?.autoPercentUsed
        let apiLimit = plan?.limit ?? periodPlan?.limit
        let apiUsed = resolveAPIUsedCents(
            percent: apiPercent,
            limitCents: apiLimit,
            explicitSpend: periodPlan?.apiSpend
        )
        let autoSpend = resolveAutoSpendCents(
            summary: summary,
            period: period,
            aggregated: aggregated,
            autoBucketModels: autoBucketModels,
            apiUsedCents: apiUsed
        )

        let apiMessage = summary?.namedModelSelectedDisplayMessage
            ?? period?.namedModelSelectedDisplayMessage
        let autoMessage = summary?.autoModelSelectedDisplayMessage
            ?? period?.autoModelSelectedDisplayMessage

        let language = LocalizationManager.resolvedLanguage()
        return [
            UsagePoolMetrics(
                id: "api",
                title: L10n.string(.poolApi, language: language),
                percent: apiPercent,
                usedCents: apiUsed,
                limitCents: apiLimit,
                spendCents: apiUsed,
                displayMessage: apiMessage
            ),
            UsagePoolMetrics(
                id: "auto",
                title: L10n.string(.poolAuto, language: language),
                percent: autoPercent,
                usedCents: nil,
                limitCents: nil,
                spendCents: autoSpend,
                displayMessage: autoMessage
            ),
        ]
    }

    /// API 已用：优先 apiPercentUsed × API 额度（与仪表盘 % 一致）。
    /// 勿盲信 period.apiSpend / includedSpend——后者常等于额度上限（如 $70），不是已用。
    static func resolveAPIUsedCents(
        percent: Double?,
        limitCents: Double?,
        explicitSpend: Double?
    ) -> Double? {
        if let percent, let limitCents {
            let fromPercent = limitCents * (percent / 100)
            // explicitSpend 若接近额度本身且与百分比明显不符，视为脏数据，忽略
            if let explicitSpend, limitCents > 0 {
                let looksLikeLimit = abs(explicitSpend - limitCents) / limitCents < 0.02
                let disagreesWithPercent = percent < 95 && abs(explicitSpend - fromPercent) / limitCents > 0.05
                if looksLikeLimit && disagreesWithPercent {
                    return fromPercent
                }
            }
            return fromPercent
        }
        return explicitSpend
    }

    /// Auto 池花费：优先 aggregated 第一方模型汇总。
    /// 注意：`bonusSpend` 常是 period.totalSpend − includedSpend（超额/bonus 口径），
    /// **不是** Auto+Composer 池花费，不能优先采用（否则会显示成 ~$253 这种偏小值）。
    static func resolveAutoSpendCents(
        summary: UsageSummary?,
        period: PeriodUsageResponse?,
        aggregated: AggregatedUsageResponse?,
        autoBucketModels: [String]?,
        apiUsedCents: Double?
    ) -> Double? {
        let periodPlan = period?.planUsage

        if let fromAggregated = poolSpendCents(
            from: aggregated,
            autoBucketModels: autoBucketModels,
            pool: .firstParty
        ) {
            return fromAggregated
        }

        if let autoSpend = periodPlan?.autoSpend, autoSpend > 0 {
            return autoSpend
        }

        let totalSpend = aggregated?.totalCostCents
            ?? periodPlan?.totalSpend
            ?? summary?.billingPlan?.used
        if let totalSpend, let apiUsedCents, totalSpend >= apiUsedCents {
            let derived = totalSpend - apiUsedCents
            if derived > 0 { return derived }
        }

        // 仅作最后兜底；多数账号此字段含义已不是 Auto 池
        if let bonusSpend = periodPlan?.bonusSpend, bonusSpend > 0 {
            return bonusSpend
        }

        return nil
    }

    static func poolSpendCents(
        from aggregated: AggregatedUsageResponse?,
        autoBucketModels: [String]?,
        pool: ModelPricingCatalog.Pool
    ) -> Double? {
        guard let aggregations = aggregated?.aggregations, !aggregations.isEmpty else { return nil }

        let total = aggregations.reduce(0.0) { sum, item in
            guard let model = item.modelIntent else { return sum }
            let itemPool = resolveUsagePool(for: model, autoBucketModels: autoBucketModels)
            guard itemPool == pool else { return sum }
            return sum + (item.totalCents ?? 0)
        }
        return total > 0 ? total : nil
    }

    /// Billing 总口径：totalPercentUsed + 全周期花费。
    /// 优先 aggregated.totalCostCents；`previousCostCents` 用于 aggregated 短暂失败时避免回落到偏小的 period.totalSpend。
    static func resolveBillingBaseline(
        summary: UsageSummary?,
        period: PeriodUsageResponse?,
        aggregated: AggregatedUsageResponse?,
        previousCostCents: Double? = nil
    ) -> UsageLimitContext? {
        let plan = summary?.billingPlan
        let periodPlan = period?.planUsage
        let officialPercent = plan?.totalPercentUsed
            ?? periodPlan?.totalPercentUsed
        let canonicalCostCents = resolveCycleCostCents(
            aggregated: aggregated,
            period: period,
            previousCostCents: previousCostCents
        )
        let pools = resolveUsagePools(summary: summary, period: period, aggregated: aggregated)
        let percent = resolveLiveCyclePercent(
            officialPercent: officialPercent,
            aggregatedCostCents: canonicalCostCents,
            periodCostCents: periodPlan?.totalSpend
        ) ?? 0

        guard percent > 0 || canonicalCostCents != nil || pools.contains(where: { $0.percent != nil }) else {
            return nil
        }

        let resolvedLimit: Double
        if let periodCost = periodPlan?.totalSpend, periodCost > 0, let officialPercent, officialPercent > 0 {
            // 官网 % 跟 period.totalSpend 走；用该比值还原 Billing 100% 额度，再按 aggregated 推活 %
            resolvedLimit = periodCost / (officialPercent / 100)
        } else if let canonicalCostCents, percent > 0 {
            resolvedLimit = canonicalCostCents / (percent / 100)
        } else if let apiLimit = plan?.limit, let apiPercent = plan?.apiPercentUsed, apiPercent > 0 {
            resolvedLimit = apiLimit / (apiPercent / 100)
        } else {
            resolvedLimit = plan?.limit ?? periodPlan?.limit ?? 0
        }

        return UsageLimitContext(
            cycleLimitCents: resolvedLimit,
            cyclePercentUsed: percent,
            cycleTotalCostCents: canonicalCostCents,
            cycleUsedCents: canonicalCostCents,
            apiPool: pools[0],
            autoPool: pools[1]
        )
    }

    /// 周期总花费：aggregated > period；若本轮没有 aggregated 且 period 明显小于已知值，保留旧值防抖动。
    static func resolveCycleCostCents(
        aggregated: AggregatedUsageResponse?,
        period: PeriodUsageResponse?,
        previousCostCents: Double? = nil
    ) -> Double? {
        if let aggregatedCost = aggregated?.totalCostCents, aggregatedCost > 0 {
            return aggregatedCost
        }
        let periodCost = period?.planUsage?.totalSpend
        if let previousCostCents, previousCostCents > 0 {
            if let periodCost {
                // period 常滞后/偏小（如 $653 vs aggregated $766）；aggregated 缺失时不要回退
                if periodCost + 1 < previousCostCents {
                    return previousCostCents
                }
                return max(periodCost, previousCostCents)
            }
            return previousCostCents
        }
        return periodCost
    }

    /// 官网 usage-summary / period 的 % 经常滞后；aggregated 已涨而 period 仍停在旧值时，按同一 Billing 额度推活百分比。
    static func resolveLiveCyclePercent(
        officialPercent: Double?,
        aggregatedCostCents: Double?,
        periodCostCents: Double?
    ) -> Double? {
        guard let officialPercent else { return nil }
        guard let aggregatedCostCents, aggregatedCostCents > 0,
              let periodCostCents, periodCostCents > 0,
              aggregatedCostCents > periodCostCents * 1.02
        else {
            return officialPercent
        }
        return officialPercent * (aggregatedCostCents / periodCostCents)
    }

    static func parseISODate(_ value: String?) -> Date? {
        guard let value else { return nil }
        if let milliseconds = Double(value), value.allSatisfy(\.isNumber) {
            return Date(timeIntervalSince1970: milliseconds / 1000)
        }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: value) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: value)
    }

    static func billingCycleRange(summary: UsageSummary?) -> (start: Date, end: Date) {
        let start = parseISODate(summary?.billingCycleStart)
            ?? Calendar.current.date(byAdding: .day, value: -30, to: Date())!
        let end = parseISODate(summary?.billingCycleEnd) ?? Date()
        return (start, end)
    }

    static func formatPercent(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.2f%%", value)
    }
}
