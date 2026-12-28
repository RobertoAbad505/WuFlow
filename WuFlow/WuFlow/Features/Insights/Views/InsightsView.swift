//
//  InsightsView.swift
//  WuFlow
//
//  Created by Roberto Ramirez on 9/7/26.
//
import SwiftUI
import SwiftData
import Charts

private enum InsightsIntention: String, CaseIterable, Identifiable {
    case all = "All"
    case increase = "Build"
    case maintain = "Flow"
    case decrease = "Reduce"
    var id: String { rawValue }
}

private enum InsightsRange: Int, CaseIterable, Identifiable {
    case week = 7
    case month = 30
    case quarter = 90

    var id: Int { rawValue }
    var title: String {
        switch self {
        case .week: "7 days"
        case .month: "30 days"
        case .quarter: "90 days"
        }
    }
}

private struct ActivityInsightSummary: Identifiable {
    let activity: Activity
    let title: String
    let detail: String
    let symbol: String
    let tint: Color

    var id: UUID { activity.id }
}

struct InsightsView: View {
    @EnvironmentObject private var router: Router
    @Query(sort: \Activity.createdAt) private var activities: [Activity]
    @Query(sort: \ProgressRecord.date, order: .reverse) private var records: [ProgressRecord]
    @Query(sort: \ObservationRecord.date, order: .reverse) private var observations: [ObservationRecord]
    @State private var range: InsightsRange = .month
    @State private var intention: InsightsIntention = .all

    private let progressCalculator = ProgressCalculator()
    private let decreaseCalculator = DecreaseActivityCalculator()

    private var cutoff: Date {
        Calendar.current.startOfDay(for: Calendar.current.date(byAdding: .day, value: -(range.rawValue - 1), to: .now) ?? .distantPast)
    }

    private var periodRecords: [ProgressRecord] {
        records.filter { $0.date >= cutoff }
    }

    private var activeDays: Int {
        Set(periodRecords.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    private var goalsMet: Int {
        activities.filter { activity in
            guard activity.type != .decrease else { return false }
            let activityRecords = records.filter { $0.activity.id == activity.id }
            let summary = progressCalculator.progress(for: activity, records: activityRecords)
            return summary.completed
        }.count
    }

    private var observationCount: Int {
        observations.filter { $0.date >= cutoff }.count
    }

    private var filteredSummaries: [ActivityInsightSummary] {
        summaries.filter { item in
            switch intention {
            case .all: true
            case .increase: item.activity.type == .increase
            case .maintain: item.activity.type == .maintain
            case .decrease: item.activity.type == .decrease
            }
        }
    }

    private var lifeAreaCounts: [(area: LifeArea, count: Int)] {
        let counts = Dictionary(grouping: periodRecords.compactMap { record -> LifeArea? in
            record.activity.lifeArea == .undefined ? nil : record.activity.lifeArea
        }, by: { $0 }).mapValues(\.count)
        return counts.map { (area: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }

    private var summaries: [ActivityInsightSummary] {
        activities.compactMap { activity in
            if activity.type == .decrease {
                let activityObservations = observations.filter { $0.activity.id == activity.id }
                let summary = decreaseCalculator.calculate(activity: activity, observations: activityObservations)
                let days = max(0, Int(summary.currentIncidentFreeDuration / 86_400))
                let recentObservations = activityObservations.filter { $0.date >= cutoff }
                let recentIncidents = recentObservations.filter { $0.kind == .incident }.count
                let latestObservation = recentObservations.max { $0.date < $1.date }
                let recentContext: String
                if recentObservations.isEmpty {
                    recentContext = "No observations in the last \(range.title)."
                } else if recentIncidents > 0 {
                    recentContext = "\(recentIncidents) incident\(recentIncidents == 1 ? "" : "s") and \(recentObservations.count - recentIncidents) other observation\(recentObservations.count - recentIncidents == 1 ? "" : "s") in the last \(range.title)."
                } else {
                    recentContext = "\(recentObservations.count) observation\(recentObservations.count == 1 ? "" : "s") logged in the last \(range.title)."
                }
                return ActivityInsightSummary(
                    activity: activity,
                    title: "\(days) incident-free \(days == 1 ? "day" : "days")",
                    detail: [recentContext, latestObservation.map { "Latest: \($0.note)" }].compactMap { $0 }.joined(separator: " "),
                    symbol: recentIncidents > 0 ? "exclamationmark.circle.fill" : "leaf.fill",
                    tint: recentIncidents > 0 ? AppColors.kinGold : AppColors.matchaSage
                )
            }

            let activityRecords = records.filter { $0.activity.id == activity.id }
            let summary = progressCalculator.progress(for: activity, records: activityRecords)
            let activityPeriodRecords = activityRecords.filter { $0.date >= cutoff }
            guard !activityPeriodRecords.isEmpty else { return nil }
            let activeCount = Set(activityPeriodRecords.map { Calendar.current.startOfDay(for: $0.date) }).count
            return ActivityInsightSummary(
                activity: activity,
                title: summary.completed ? "Goal met for this period" : "Active on \(activeCount) \(activeCount == 1 ? "day" : "days")",
                detail: summary.completed
                    ? "You reached \(Int(summary.goal)) \(activity.measurement.displayName.lowercased()) for your \(activity.goalPeriod.displayName.lowercased()) goal."
                    : "Current progress: \(summary.description(activity.measurement)). Keep building at your own pace.",
                symbol: activity.type == .increase ? "arrow.up.right" : "equal",
                tint: activity.type == .increase ? AppColors.matchaSage : AppColors.oceanBlue
            )
        }
    }

    var body: some View {
        ZStack {
            AppColors.canvas.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    rangePicker
                    overview
                    lifeAreaSection
                    activityInsights
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 32)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Insights")
                .font(.largeTitle.bold())
                .foregroundStyle(AppColors.midnightNavy)
            Text("Patterns from the habits you’re building, keeping, and changing.")
                .font(.subheadline)
                .foregroundStyle(AppColors.secondaryText)
        }
        .padding(.top, 8)
    }

    private var rangePicker: some View {
        Picker("Time range", selection: $range) {
            ForEach(InsightsRange.allCases) { item in
                Text(item.title).tag(item)
            }
        }
        .pickerStyle(.segmented)
        .tint(AppColors.midnightNavy)
        .padding(5)
        .background(AppColors.surface.opacity(0.9), in: Capsule())
    }

    private var overview: some View {
        HStack(spacing: 10) {
            metricCard(value: "\(activeDays)", label: "active days", symbol: "calendar", tint: AppColors.oceanBlue)
            metricCard(value: "\(goalsMet)", label: "goals met", symbol: "checkmark.circle", tint: AppColors.matchaSage)
            metricCard(value: "\(observationCount)", label: "observations", symbol: "eye", tint: AppColors.kinGold)
        }
    }

    private func metricCard(value: String, label: String, symbol: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbol).foregroundStyle(tint)
            Text(value).font(.title2.bold()).foregroundStyle(AppColors.midnightNavy)
            Text(label).font(.caption).foregroundStyle(AppColors.secondaryText).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(AppColors.surface.opacity(0.9), lineWidth: 1))
    }

    private var activityInsights: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Activity patterns").font(.title3.bold()).foregroundStyle(AppColors.midnightNavy)
                Spacer()
                Text(range.title).font(.caption.weight(.medium)).foregroundStyle(AppColors.secondaryText)
            }
            intentionPicker
            if filteredSummaries.isEmpty {
                ContentUnavailableView {
                    Label("Your insights will grow with your records", systemImage: "chart.bar.xaxis")
                } description: {
                    Text("Add progress or an observation to start seeing patterns here.")
                }
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background(AppColors.surface.opacity(0.9), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            } else {
                ForEach(filteredSummaries) { item in
                    Button {
                        router.insightsPath.append(ActivitiesRoute.detail(item.activity))
                    } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: item.symbol)
                            .font(.headline)
                            .foregroundStyle(item.tint)
                            .frame(width: 38, height: 38)
                            .background(item.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.activity.name).font(.headline).foregroundStyle(AppColors.midnightNavy)
                            Text(item.title).font(.subheadline.weight(.semibold)).foregroundStyle(AppColors.midnightNavy)
                            Text(item.detail).font(.caption).foregroundStyle(AppColors.secondaryText)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(AppColors.surface.opacity(0.9), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityHint("Opens activity details")
                }
            }
        }
    }

    private var intentionPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(InsightsIntention.allCases) { option in
                    Button(option.rawValue) { intention = option }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(intention == option ? AppColors.surface : AppColors.midnightNavy)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(intention == option ? AppColors.midnightNavy : AppColors.surface, in: Capsule())
                        .accessibilityAddTraits(intention == option ? .isSelected : [])
                }
            }
        }
    }

    private var lifeAreaSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Where you’ve been showing up")
                .font(.title3.bold())
                .foregroundStyle(AppColors.midnightNavy)
            Text("Share of your recorded progress by life area in the last \(range.title). This reflects logging activity, not a measure of improvement.")
                .font(.caption)
                .foregroundStyle(AppColors.secondaryText)
            if lifeAreaCounts.isEmpty {
                Text("Life-area patterns will appear after you record progress.")
                    .font(.subheadline)
                    .foregroundStyle(AppColors.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(AppColors.surface.opacity(0.9), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else {
                Chart(lifeAreaCounts, id: \.area) { item in
                    BarMark(x: .value("Records", item.count), y: .value("Life area", item.area.title))
                        .foregroundStyle(item.area.color)
                        .cornerRadius(5)
                }
                .chartXAxis { AxisMarks(position: .bottom) }
                .chartYAxis { AxisMarks(position: .leading) }
                .frame(height: CGFloat(lifeAreaCounts.count * 42 + 24))
                .padding(14)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
    }
}

#Preview {
    InsightsView()
}
