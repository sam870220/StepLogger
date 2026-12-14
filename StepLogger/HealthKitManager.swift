import Foundation
import HealthKit

/// 一筆由本 app 寫入的步數紀錄
struct StepEntry: Identifiable {
    let id: UUID
    let steps: Int
    let start: Date
    let end: Date
    let sample: HKQuantitySample
}

enum EntryValidationError: LocalizedError {
    case notPositive
    case tooMany(max: Int)
    case endNotAfterStart
    case inFuture
    case tooOld(days: Int)
    case unrealisticPace(minutes: Int, max: Int)

    var errorDescription: String? {
        switch self {
        case .notPositive:
            return "請輸入大於 0 的步數。"
        case .tooMany(let max):
            return "單筆最多只能補登 \(max.formatted()) 步。"
        case .endNotAfterStart:
            return "結束時間必須晚於開始時間。"
        case .inFuture:
            return "不能補登未來時間的步數。"
        case .tooOld(let days):
            return "只能補登最近 \(days) 天內的步數。"
        case .unrealisticPace(let minutes, let max):
            return "以 \(minutes) 分鐘來說，最多只能補登 \(max.formatted()) 步。請確認步數或時間是否正確。"
        }
    }
}

@MainActor
final class HealthKitManager: ObservableObject {
    // 合理性限制：避免被當成灌步數工具
    nonisolated static let maxStepsPerEntry = 50_000
    nonisolated static let maxStepsPerMinute = 220
    nonisolated static let maxDaysBack = 30

    let isAvailable = HKHealthStore.isHealthDataAvailable()

    @Published private(set) var authStatus: HKAuthorizationStatus = .notDetermined
    @Published private(set) var entries: [StepEntry] = []
    @Published private(set) var todayTotal: Int?

    private let store = HKHealthStore()
    private let stepType = HKQuantityType(.stepCount)

    var canWrite: Bool { authStatus == .sharingAuthorized }

    // MARK: - 權限

    func refreshAuthorizationStatus() {
        if DemoMode.isOn { applyDemo(); return }
        guard isAvailable else { return }
        authStatus = store.authorizationStatus(for: stepType)
    }

    func requestAuthorization() async throws {
        guard isAvailable else { return }
        try await store.requestAuthorization(toShare: [stepType], read: [stepType])
        refreshAuthorizationStatus()
        await reload()
    }

    // MARK: - 驗證

    nonisolated static func validate(steps: Int, start: Date, end: Date, now: Date = .now) throws {
        guard steps > 0 else { throw EntryValidationError.notPositive }
        guard steps <= maxStepsPerEntry else { throw EntryValidationError.tooMany(max: maxStepsPerEntry) }
        guard end > start else { throw EntryValidationError.endNotAfterStart }
        guard end <= now.addingTimeInterval(60) else { throw EntryValidationError.inFuture }

        let earliest = Calendar.current.date(byAdding: .day, value: -maxDaysBack, to: now) ?? now
        guard start >= earliest else { throw EntryValidationError.tooOld(days: maxDaysBack) }

        let minutes = max(1, Int((end.timeIntervalSince(start) / 60).rounded(.up)))
        let maxForDuration = minutes * maxStepsPerMinute
        guard steps <= maxForDuration else {
            throw EntryValidationError.unrealisticPace(minutes: minutes, max: maxForDuration)
        }
    }

    // MARK: - 寫入 / 刪除

    func addEntry(steps: Int, start: Date, end: Date) async throws {
        try Self.validate(steps: steps, start: start, end: end)

        let metadata: [String: Any] = [
            HKMetadataKeyWasUserEntered: true   // 在「健康」app 中標示為手動輸入
        ]

        let sample = HKQuantitySample(
            type: stepType,
            quantity: HKQuantity(unit: .count(), doubleValue: Double(steps)),
            start: start,
            end: end,
            metadata: metadata
        )
        try await store.save(sample)
        await reload()
    }

    func delete(_ entry: StepEntry) async throws {
        try await store.delete(entry.sample)
        await reload()
    }

    // MARK: - 示範資料（只用於截圖）

    private func applyDemo() {
        authStatus = .sharingAuthorized
        todayTotal = 6_482
        let now = Date.now
        let samples: [(Int, Double, Int)] = [(3_000, 2, 30), (1_000, 26, 10), (5_000, 50, 50), (3_000, 74, 30)]
        entries = samples.map { steps, hoursAgo, minutes in
            let end = now.addingTimeInterval(-hoursAgo * 3600)
            let start = end.addingTimeInterval(-Double(minutes) * 60)
            let sample = HKQuantitySample(type: stepType,
                                          quantity: HKQuantity(unit: .count(), doubleValue: Double(steps)),
                                          start: start, end: end)
            return StepEntry(id: sample.uuid, steps: steps, start: start, end: end, sample: sample)
        }
    }

    // MARK: - 讀取

    /// 重新讀取本 app 寫入的紀錄與今日總步數
    func reload() async {
        if DemoMode.isOn { applyDemo(); return }
        guard isAvailable else { return }

        // 只查「本 app」寫入的資料（即使使用者拒絕讀取權限，仍可讀到自己寫入的資料）
        let fromThisApp = HKQuery.predicateForObjects(from: HKSource.default())
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: stepType, predicate: fromThisApp)],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
            limit: 300
        )

        if let samples = try? await descriptor.result(for: store) {
            entries = samples.map { sample in
                StepEntry(
                    id: sample.uuid,
                    steps: Int(sample.quantity.doubleValue(for: .count())),
                    start: sample.startDate,
                    end: sample.endDate,
                    sample: sample
                )
            }
        }

        todayTotal = try? await fetchTodayTotal()
    }

    /// 今天所有來源的總步數（「健康」會依來源優先順序去除重疊）
    private func fetchTodayTotal() async throws -> Int? {
        let startOfDay = Calendar.current.startOfDay(for: .now)
        let range = HKQuery.predicateForSamples(withStart: startOfDay, end: .now)
        let descriptor = HKStatisticsQueryDescriptor(
            predicate: .quantitySample(type: stepType, predicate: range),
            options: .cumulativeSum
        )
        guard let sum = try await descriptor.result(for: store)?.sumQuantity() else { return 0 }
        return Int(sum.doubleValue(for: .count()))
    }
}
