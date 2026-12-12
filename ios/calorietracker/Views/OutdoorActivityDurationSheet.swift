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
    let onLog: (_ minutes: Int, _ intensity: StrengthWorkoutIntensity) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var customMinutes = ""
    @State private var intensity: StrengthWorkoutIntensity = .moderate
    @State private var isSubmitting = false
    @FocusState private var customFocused: Bool

    private var selectedMinutes: Int? {
        Int(customMinutes.filter(\.isNumber)).flatMap { (1...600).contains($0) ? $0 : nil }
    }

    private func submit(_ minutes: Int) {
        guard !isSubmitting else { return }
        isSubmitting = true
        onLog(minutes, intensity)
        dismiss()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Chosen before the duration because the presets log immediately.
                    Text("运动强度")
                        .font(.system(.title3, design: .rounded, weight: .semibold))

                    Picker("运动强度", selection: $intensity) {
                        ForEach(StrengthWorkoutIntensity.allCases) { option in
                            Text(option.localizedTitle).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .disabled(isSubmitting)

                    Text("运动时长")
                        .font(.system(.title3, design: .rounded, weight: .semibold))

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(OutdoorActivitySettings.durationPresets, id: \.self) { minutes in
                            Button {
                                submit(minutes)
                            } label: {
                                Text("\(minutes) 分钟")
                                    .font(.system(.headline, design: .rounded, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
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
                        Label("记录\(activity.title)", systemImage: activity.systemImage)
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
