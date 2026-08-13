import Foundation

extension ModelPricingCatalog {
    static func utcDate(year: Int, month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.calendar = Calendar(identifier: .gregorian)
        components.timeZone = TimeZone(secondsFromGMT: 0)
        components.year = year
        components.month = month
        components.day = day
        return components.date ?? .distantPast
    }

    /// OpenAI GPT-5.6 Luna/Terra 降价生效日（UTC）
    static let gpt56PriceCutUTC = utcDate(year: 2026, month: 7, day: 30)

    /// Claude Sonnet 5 促销结束日（UTC）：2026-09-01 起恢复标准价
    static let claudeSonnet5PromoEndUTC = utcDate(year: 2026, month: 9, day: 1)

    /// Grok 4.6 上市 50% 折扣结束（UTC）：2026-08-12 起一周
    static let grok46LaunchDiscountEndUTC = utcDate(year: 2026, month: 8, day: 19)

    static let entries: [(slugs: [String], rule: Rule)] = [
        (["auto", "default"], Rule(
            displayName: "Auto",
            provider: "Cursor",
            pool: .firstParty,
            inputPerMillion: 1.25,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.25,
            outputPerMillion: 6.0,
            notes: "输入与缓存写入合并计费 $1.25/1M；由 Cursor 自动选模型。事件里常见 model=default。"
        )),
        (["composer-2.5-fast", "composer-2-fast"], Rule(
            displayName: "Composer 2.5 (Fast)",
            provider: "Cursor",
            pool: .firstParty,
            inputPerMillion: 3.0,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.5,
            outputPerMillion: 15.0,
            notes: "Composer Fast 不是标准价的 2 倍，按官网独立单价。",
            isFastVariant: true
        )),
        (["composer-2.5", "composer-2"], Rule(
            displayName: "Composer 2.5",
            provider: "Cursor",
            pool: .firstParty,
            inputPerMillion: 0.5,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.2,
            outputPerMillion: 2.5,
            notes: "Cursor 自研 Agent 模型，走第一方模型池。"
        )),
        (["agent_review", "agent-review"], Rule(
            displayName: "Agent Review",
            provider: "Cursor",
            pool: .api,
            inputPerMillion: nil,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: nil,
            outputPerMillion: nil,
            notes: "走 API 池（与 Cursor 官网 Included Usage 一致）。"
        )),
        (["composer-1"], Rule(
            displayName: "Composer 1",
            provider: "Cursor",
            pool: .api,
            inputPerMillion: 1.25,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.125,
            outputPerMillion: 10.0,
            notes: nil
        )),
        (["grok-4.6-fast"], Rule(
            displayName: "Grok 4.6 (Fast)",
            provider: "Cursor × SpaceXAI",
            pool: .firstParty,
            inputPerMillion: 2.0,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.5,
            outputPerMillion: 6.0,
            notes: "2026-08-12 起一周 50% 上市折扣；结束后为 $4/$1/$12。",
            isFastVariant: true
        )),
        (["grok-4.6"], Rule(
            displayName: "Grok 4.6",
            provider: "Cursor × SpaceXAI",
            pool: .firstParty,
            inputPerMillion: 1.0,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.25,
            outputPerMillion: 3.0,
            notes: "2026-08-12 起一周 50% 上市折扣；结束后为 $2/$0.5/$6。"
        )),
        (["grok-4.5-fast"], Rule(
            displayName: "Grok 4.5 (Fast)",
            provider: "Cursor × SpaceXAI",
            pool: .firstParty,
            inputPerMillion: 4.0,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 1.0,
            outputPerMillion: 12.0,
            notes: "第一方模型池 Fast 档，标准价 2 倍。",
            isFastVariant: true
        )),
        (["grok-4.5"], Rule(
            displayName: "Grok 4.5",
            provider: "Cursor × SpaceXAI",
            pool: .firstParty,
            inputPerMillion: 2.0,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.5,
            outputPerMillion: 6.0,
            notes: "第一方模型池；欧盟地区暂不可用。"
        )),
        (["claude-4-sonnet", "claude-sonnet-4"], Rule(
            displayName: "Claude 4 Sonnet",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 3.0,
            cacheWritePerMillion: 3.75,
            cacheReadPerMillion: 0.3,
            outputPerMillion: 15.0,
            notes: "Thinking 变体在旧按次计费方案中计 2 次请求。"
        )),
        (["claude-4-sonnet-1m"], Rule(
            displayName: "Claude 4 Sonnet 1M",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 6.0,
            cacheWritePerMillion: 7.5,
            cacheReadPerMillion: 0.6,
            outputPerMillion: 22.5,
            notes: "超大上下文窗口，输入超 200k 时费用翻倍。"
        )),
        (["claude-4.5-haiku", "claude-haiku-4.5"], Rule(
            displayName: "Claude 4.5 Haiku",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 1.0,
            cacheWritePerMillion: 1.25,
            cacheReadPerMillion: 0.1,
            outputPerMillion: 5.0,
            notes: nil
        )),
        (["claude-4.5-opus", "claude-opus-4.5"], Rule(
            displayName: "Claude 4.5 Opus",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 5.0,
            cacheWritePerMillion: 6.25,
            cacheReadPerMillion: 0.5,
            outputPerMillion: 25.0,
            notes: "旧按次方案需开启 Max Mode。"
        )),
        (["claude-4.5-sonnet", "claude-sonnet-4.5"], Rule(
            displayName: "Claude 4.5 Sonnet",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 3.0,
            cacheWritePerMillion: 3.75,
            cacheReadPerMillion: 0.3,
            outputPerMillion: 15.0,
            notes: "Max Mode 下支持最高 1M 上下文，单价不变。"
        )),
        (["claude-4.6-opus", "claude-opus-4.6"], Rule(
            displayName: "Claude 4.6 Opus",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 5.0,
            cacheWritePerMillion: 6.25,
            cacheReadPerMillion: 0.5,
            outputPerMillion: 25.0,
            notes: nil
        )),
        (["claude-4.6-sonnet", "claude-sonnet-4.6"], Rule(
            displayName: "Claude 4.6 Sonnet",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 3.0,
            cacheWritePerMillion: 3.75,
            cacheReadPerMillion: 0.3,
            outputPerMillion: 15.0,
            notes: nil
        )),
        (["claude-4.7-opus", "claude-opus-4.7"], Rule(
            displayName: "Claude 4.7 Opus",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 5.0,
            cacheWritePerMillion: 6.25,
            cacheReadPerMillion: 0.5,
            outputPerMillion: 25.0,
            notes: nil
        )),
        (["claude-opus-4.7-fast", "claude-4.7-opus-fast"], Rule(
            displayName: "Claude Opus 4.7 (Fast)",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 30.0,
            cacheWritePerMillion: 37.5,
            cacheReadPerMillion: 3.0,
            outputPerMillion: 150.0,
            notes: "快速模式，限量研究预览。",
            isFastVariant: true
        )),
        (["claude-opus-4.8-fast", "claude-4.8-opus-fast"], Rule(
            displayName: "Claude Opus 4.8 (Fast)",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 10.0,
            cacheWritePerMillion: 12.5,
            cacheReadPerMillion: 1.0,
            outputPerMillion: 50.0,
            notes: "Fast 模式单价为 Opus 4.7 Fast 的 1/3。",
            isFastVariant: true
        )),
        (["claude-opus-4.8", "claude-4.8-opus"], Rule(
            displayName: "Claude Opus 4.8",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 5.0,
            cacheWritePerMillion: 6.25,
            cacheReadPerMillion: 0.5,
            outputPerMillion: 25.0,
            notes: "Fast 模式单价为 Opus 4.7 Fast 的 1/3。"
        )),
        (["claude-opus-5", "claude-5-opus"], Rule(
            displayName: "Claude Opus 5",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 5.0,
            cacheWritePerMillion: 6.25,
            cacheReadPerMillion: 0.5,
            outputPerMillion: 25.0,
            notes: "旧按次方案需 Max Mode；扩展上下文无加价。"
        )),
        (["claude-sonnet-5"], Rule(
            displayName: "Claude Sonnet 5",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 3.0,
            cacheWritePerMillion: 3.75,
            cacheReadPerMillion: 0.3,
            outputPerMillion: 15.0,
            notes: "标准价；2026-08-31 前促销价为 $2/$10。"
        )),
        (["claude-fable-5"], Rule(
            displayName: "Claude Fable 5",
            provider: "Anthropic",
            pool: .api,
            inputPerMillion: 10.0,
            cacheWritePerMillion: 12.5,
            cacheReadPerMillion: 1.0,
            outputPerMillion: 50.0,
            notes: "约为 Claude Opus 5 的 2 倍价格；企业需数据留存审批。"
        )),
        (["gemini-2.5-flash"], Rule(
            displayName: "Gemini 2.5 Flash",
            provider: "Google",
            pool: .api,
            inputPerMillion: 0.3,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.03,
            outputPerMillion: 2.5,
            notes: nil
        )),
        (["gemini-3-flash"], Rule(
            displayName: "Gemini 3 Flash",
            provider: "Google",
            pool: .api,
            inputPerMillion: 0.5,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.05,
            outputPerMillion: 3.0,
            notes: nil
        )),
        (["gemini-3-pro"], Rule(
            displayName: "Gemini 3 Pro",
            provider: "Google",
            pool: .api,
            inputPerMillion: 2.0,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.2,
            outputPerMillion: 12.0,
            notes: nil
        )),
        (["gemini-3.1-pro"], Rule(
            displayName: "Gemini 3.1 Pro",
            provider: "Google",
            pool: .api,
            inputPerMillion: 2.0,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.2,
            outputPerMillion: 12.0,
            notes: nil
        )),
        (["gemini-3.5-flash"], Rule(
            displayName: "Gemini 3.5 Flash",
            provider: "Google",
            pool: .api,
            inputPerMillion: 1.5,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.15,
            outputPerMillion: 9.0,
            notes: nil
        )),
        (["gemini-3.6-flash"], Rule(
            displayName: "Gemini 3.6 Flash",
            provider: "Google",
            pool: .api,
            inputPerMillion: 1.5,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.15,
            outputPerMillion: 7.5,
            notes: nil
        )),
        (["gpt-5-fast"], Rule(
            displayName: "GPT-5 Fast",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 2.5,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.25,
            outputPerMillion: 20.0,
            notes: "速度更快，价格为标准版 2 倍。",
            isFastVariant: true
        )),
        (["gpt-5"], Rule(
            displayName: "GPT-5",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 1.25,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.125,
            outputPerMillion: 10.0,
            notes: nil,
            fastModeMultiplier: 2
        )),
        (["gpt-5-mini"], Rule(
            displayName: "GPT-5 Mini",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 0.25,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.025,
            outputPerMillion: 2.0,
            notes: nil
        )),
        (["gpt-5-codex", "gpt-5.1-codex", "gpt-5.1-codex-max"], Rule(
            displayName: "GPT-5 Codex",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 1.25,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.125,
            outputPerMillion: 10.0,
            notes: nil,
            fastModeMultiplier: 2
        )),
        (["gpt-5.1-codex-mini"], Rule(
            displayName: "GPT-5.1 Codex Mini",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 0.25,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.025,
            outputPerMillion: 2.0,
            notes: "限流为 Codex 标准的 4 倍。"
        )),
        (["gpt-5.2", "gpt-5.2-codex"], Rule(
            displayName: "GPT-5.2",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 1.75,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.175,
            outputPerMillion: 14.0,
            notes: nil,
            fastModeMultiplier: 2
        )),
        (["gpt-5.3-codex"], Rule(
            displayName: "GPT-5.3 Codex",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 1.75,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.175,
            outputPerMillion: 14.0,
            notes: nil,
            fastModeMultiplier: 2
        )),
        (["gpt-5.4"], Rule(
            displayName: "GPT-5.4",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 2.5,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.25,
            outputPerMillion: 15.0,
            notes: "缓存输入 90% 折扣；Fast 模式价格 2 倍；Max 超 1M 输入 2 倍。",
            fastModeMultiplier: 2
        )),
        (["gpt-5.4-mini"], Rule(
            displayName: "GPT-5.4 Mini",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 0.75,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.075,
            outputPerMillion: 4.5,
            notes: nil
        )),
        (["gpt-5.4-nano"], Rule(
            displayName: "GPT-5.4 Nano",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 0.2,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.02,
            outputPerMillion: 1.25,
            notes: nil
        )),
        (["gpt-5.5"], Rule(
            displayName: "GPT-5.5",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 5.0,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.5,
            outputPerMillion: 30.0,
            notes: "Max 超 1M 输入 2 倍；Fast 模式价格更高。",
            fastModeMultiplier: 2
        )),
        (["gpt-5.6-luna"], Rule(
            displayName: "GPT-5.6 Luna",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 0.2,
            cacheWritePerMillion: 0.25,
            cacheReadPerMillion: 0.02,
            outputPerMillion: 1.2,
            notes: "2026-07-30 降价 80%；缓存写入按未缓存输入价的 1.25 倍；Fast 模式价格 2 倍。",
            fastModeMultiplier: 2
        )),
        (["gpt-5.6-sol"], Rule(
            displayName: "GPT-5.6 Sol",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 5.0,
            cacheWritePerMillion: 6.25,
            cacheReadPerMillion: 0.5,
            outputPerMillion: 30.0,
            notes: "缓存写入按未缓存输入价的 1.25 倍；Fast 模式价格 2 倍；Max 超 1M 输入 2 倍。",
            fastModeMultiplier: 2
        )),
        (["gpt-5.6-terra"], Rule(
            displayName: "GPT-5.6 Terra",
            provider: "OpenAI",
            pool: .api,
            inputPerMillion: 2.0,
            cacheWritePerMillion: 2.5,
            cacheReadPerMillion: 0.2,
            outputPerMillion: 12.0,
            notes: "2026-07-30 降价 20%；缓存写入按未缓存输入价的 1.25 倍；Fast 模式价格 2 倍。",
            fastModeMultiplier: 2
        )),
        (["glm-5.2"], Rule(
            displayName: "GLM 5.2",
            provider: "Z.ai",
            pool: .api,
            inputPerMillion: 1.4,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.26,
            outputPerMillion: 4.4,
            notes: nil
        )),
        (["kimi-k2.7-code"], Rule(
            displayName: "Kimi K2.7 Code",
            provider: "Moonshot",
            pool: .api,
            inputPerMillion: 0.95,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.19,
            outputPerMillion: 4.0,
            notes: nil
        )),
        (["kimi-k3"], Rule(
            displayName: "Kimi K3",
            provider: "Moonshot",
            pool: .api,
            inputPerMillion: 3.0,
            cacheWritePerMillion: nil,
            cacheReadPerMillion: 0.3,
            outputPerMillion: 15.0,
            notes: "扩展上下文无加价；无单独缓存写入费。"
        )),
    ]

    static let versionSchedules: [String: [PricingVersion]] = [
        "gpt-5.6-luna": [
            PricingVersion(
                effectiveFrom: .distantPast,
                inputPerMillion: 1.0,
                cacheWritePerMillion: 1.25,
                cacheReadPerMillion: 0.1,
                outputPerMillion: 6.0,
                notes: "2026-07-30 前单价；缓存写入按未缓存输入价的 1.25 倍。"
            ),
            PricingVersion(
                effectiveFrom: gpt56PriceCutUTC,
                inputPerMillion: 0.2,
                cacheWritePerMillion: 0.25,
                cacheReadPerMillion: 0.02,
                outputPerMillion: 1.2,
                notes: "2026-07-30 起降价 80%；缓存写入按未缓存输入价的 1.25 倍；Fast 模式价格 2 倍。"
            ),
        ],
        "gpt-5.6-terra": [
            PricingVersion(
                effectiveFrom: .distantPast,
                inputPerMillion: 2.5,
                cacheWritePerMillion: 3.125,
                cacheReadPerMillion: 0.25,
                outputPerMillion: 15.0,
                notes: "2026-07-30 前单价；缓存写入按未缓存输入价的 1.25 倍。"
            ),
            PricingVersion(
                effectiveFrom: gpt56PriceCutUTC,
                inputPerMillion: 2.0,
                cacheWritePerMillion: 2.5,
                cacheReadPerMillion: 0.2,
                outputPerMillion: 12.0,
                notes: "2026-07-30 起降价 20%；缓存写入按未缓存输入价的 1.25 倍；Fast 模式价格 2 倍。"
            ),
        ],
        "claude-sonnet-5": [
            PricingVersion(
                effectiveFrom: .distantPast,
                inputPerMillion: 2.0,
                cacheWritePerMillion: 2.5,
                cacheReadPerMillion: 0.2,
                outputPerMillion: 10.0,
                notes: "促销至 2026-08-31：输入 $2/M、输出 $10/M。"
            ),
            PricingVersion(
                effectiveFrom: claudeSonnet5PromoEndUTC,
                inputPerMillion: 3.0,
                cacheWritePerMillion: 3.75,
                cacheReadPerMillion: 0.3,
                outputPerMillion: 15.0,
                notes: "2026-09-01 起恢复标准价。"
            ),
        ],
        "grok-4.6": [
            PricingVersion(
                effectiveFrom: .distantPast,
                inputPerMillion: 1.0,
                cacheWritePerMillion: nil,
                cacheReadPerMillion: 0.25,
                outputPerMillion: 3.0,
                notes: "上市一周 50% 折扣（2026-08-12 起）：$1 / $0.25 / $3。"
            ),
            PricingVersion(
                effectiveFrom: grok46LaunchDiscountEndUTC,
                inputPerMillion: 2.0,
                cacheWritePerMillion: nil,
                cacheReadPerMillion: 0.5,
                outputPerMillion: 6.0,
                notes: "2026-08-19 起恢复标准价 $2 / $0.5 / $6。"
            ),
        ],
        "grok-4.6-fast": [
            PricingVersion(
                effectiveFrom: .distantPast,
                inputPerMillion: 2.0,
                cacheWritePerMillion: nil,
                cacheReadPerMillion: 0.5,
                outputPerMillion: 6.0,
                notes: "上市一周 50% 折扣（2026-08-12 起）：Fast $2 / $0.5 / $6。"
            ),
            PricingVersion(
                effectiveFrom: grok46LaunchDiscountEndUTC,
                inputPerMillion: 4.0,
                cacheWritePerMillion: nil,
                cacheReadPerMillion: 1.0,
                outputPerMillion: 12.0,
                notes: "2026-08-19 起恢复 Fast 标准价 $4 / $1 / $12。"
            ),
        ],
    ]
}
