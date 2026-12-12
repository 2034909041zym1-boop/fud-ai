import SwiftUI

struct OutdoorActivityDurationSheet: View {
    enum ActivityKind: Identifiable {
        case walking
        case inclineWalk
        case running

        var id: Self { self }

        var title: String {
            switch self {
            case .walking: return "步行"
            case .inclineWalk: return "爬坡"
            case .running: return "跑步"
            }
        }

        var systemImage: String {
            switch self {
            case .walking: return "figure.walk"
            case .inclineWalk: return "figure.hiking"
            case .running: return "figure.run"
            }
        }
    }

    let activity: ActivityKind
    let bodyWeightKg: Double
    let onLog: (_ minutes: Int, _ intensity: StrengthWorkoutIntensity, _ inclinePercent: Double?, _ speedKmh: Double?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var customMinutes = ""
    @State private var intensity: StrengthWorkoutIntensity = .moderate
    @State private var inclinePercent: Double = 12
    @State private var speedKmh: Double = 4.5
    @State private var isSubmitting = false
    @FocusState private var customFocused: Bool

    private let inclinePresets: [Double] = [6, 9, 12, 15]
    private let speedPresets: [Double] = [3.5, 4.5, 5.0, 6.0]

    private var selectedMinutes: Int? {
        Int(customMinutes.filter(\.isNumber)).flatMap { (1...600).contains($0) ? $0 : nil }
    }

    private func estimatedInclineKcal(minutes: Int) -> Int {
        let grossMET = StrengthWorkoutBurnEstimator.inclineWalkGrossMET(
            inclinePercent: inclinePercent,
            speedKmh: speedKmh
        )
        let kcal = StrengthWorkoutBurnEstimator.netActiveCalories(
            grossMET: grossMET,
            bodyWeightKg: bodyWeightKg,
            minutes: Double(minutes)
        )
        return max(Int(kcal.rounded()), 1)
    }

    private func submit(_ minutes: Int) {
        guard !isSubmitting else { return }
        isSubmitting = true
        if activity == .inclineWalk {
            let autoIntensity: StrengthWorkoutIntensity = inclinePercent >= 12 ? .vigorous : (inclinePercent >= 6 ? .moderate : .light)
            onLog(minutes, autoIntensity, inclinePercent, speedKmh)
        } else {
            onLog(minutes, intensity, nil, nil)
        }
        dismiss()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if activity == .inclineWalk {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("坡度")
                                    .font(.system(.title3, design: .rounded, weight: .semibold))
                                Spacer()
                                Stepper("\(Int(inclinePercent))%", value: $inclinePercent, in: 0...30, step: 1)
                                    .labelsHidden()
                                Text("\(Int(inclinePercent))%")
                                    .font(.system(.headline, design: .rounded, weight: .bold))
                                    .foregroundStyle(AppColors.calorie)
                                    .frame(minWidth: 46, alignment: .trailing)
                            }
                            HStack(spacing: 8) {
                                ForEach(inclinePresets, id: \.self) { preset in
                                    Button {
                                        inclinePercent = preset
                                    } label: {
                                        Text("\(Int(preset))%")
                                            .font(.system(.subheadline, design: .rounded, weight: .semibold))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                            .foregroundStyle(Int(inclinePercent) == Int(preset) ? .white : AppColors.calorie)
                                            .background(
                                                Int(inclinePercent) == Int(preset) ? AppColors.calorie : AppColors.calorie.opacity(0.12),
                                                in: RoundedRectangle(cornerRadius: 10)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("速度")
                                    .font(.system(.title3, design: .rounded, weight: .semibold))
                                Spacer()
                                Stepper("", value: $speedKmh, in: 1.5...10.0, step: 0.5)
                                    .labelsHidden()
                                Text(String(format: "%.1f km/h", speedKmh))
                                    .font(.system(.headline, design: .rounded, weight: .bold))
                                    .foregroundStyle(AppColors.calorie)
                                    .frame(minWidth: 82, alignment: .trailing)
                            }
                            HStack(spacing: 8) {
                                ForEach(speedPresets, id: \.self) { preset in
                                    Button {
                                        speedKmh = preset
                                    } label: {
                                        Text(String(format: "%.1f", preset))
                                            .font(.system(.subheadline, design: .rounded, weight: .semibold))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                            .foregroundStyle(abs(speedKmh - preset) < 0.05 ? .white : AppColors.calorie)
                                            .background(
                                                abs(speedKmh - preset) < 0.05 ? AppColors.calorie : AppColors.calorie.opacity(0.12),
                                                in: RoundedRectangle(cornerRadius: 10)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Text("按当前体重 \(Int(bodyWeightKg.rounded()))kg + ACSM 坡度速度公式估算（30 分钟约 \(estimatedInclineKcal(minutes: 30)) kcal）")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(.secondary)
                    } else {
                        Text("运动强度")
                            .font(.system(.title3, design: .rounded, weight: .semibold))

                        Picker("运动强度", selection: $intensity) {
                            ForEach(StrengthWorkoutIntensity.allCases) { option in
                                Text(option.localizedTitle).tag(option)
                            }
                        }
                        .pickerStyle(.segmented)
                        .disabled(isSubmitting)
                    }

                    Text("运动时长")
                        .font(.system(.title3, design: .rounded, weight: .semibold))

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(OutdoorActivitySettings.durationPresets, id: \.self) { minutes in
                            Button {
                                submit(minutes)
                            } label: {
                                VStack(spacing: 2) {
                                    Text("\(minutes) 分钟")
                                        .font(.system(.headline, design: .rounded, weight: .semibold))
                                    if activity == .inclineWalk {
                                        Text("约 \(estimatedInclineKcal(minutes: minutes)) kcal")
                                            .font(.system(.caption2, design: .rounded))
                                            .opacity(0.85)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .foregroundStyle(AppColors.calorie)
                                .background(AppColors.calorie.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                            .disabled(isSubmitting)
                        }
                    }

                    HStack {
                        TextField("自定义分钟", text: $customMinutes)
                            .keyboardType(.numberPad)
                            .focused($customFocused)
                            .onChange(of: customMinutes) { _, value in
                                customMinutes = String(value.filter(\.isNumber).prefix(3))
                            }
                        Text("分钟")
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(AppColors.appCard)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    Button {
                        guard let selectedMinutes else { return }
                        submit(selectedMinutes)
                    } label: {
                        let suffix = (activity == .inclineWalk && selectedMinutes != nil)
                            ? "（约 \(estimatedInclineKcal(minutes: selectedMinutes!)) kcal）"
                            : ""
                        Label("记录\(activity.title)\(suffix)", systemImage: activity.systemImage)
                            .font(.system(.headline, design: .rounded, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(.white)
                            .background(AppColors.calorie, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(selectedMinutes == nil || isSubmitting)
                }
                .padding(20)
            }
            .background(AppColors.appBackground)
            .navigationTitle(activity.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
