import SwiftData
import SwiftUI

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var catalog: [Exercise]

    var onComplete: (UserProfile) -> Void

    @State private var step = 0
    @State private var name = ""
    @State private var goal: PrimaryGoal = .hypertrophy
    @State private var experience: ExperienceLevel = .beginner
    @State private var daysPerWeek = 3
    @State private var durationMinutes = 45
    @State private var equipment: Set<EquipmentType> = [.fullGym]
    @FocusState private var isNameFocused: Bool
    @State private var isCreatingProfile = false
    @State private var creationError: String?

    var body: some View {
        ZStack {
            Color.ironBackground
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { dismissNameKeyboard() }

            ScrollView {
                VStack(spacing: Spacing.lg) {
                Image("wwLogoMark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 84, height: 84)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                currentStep
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let creationError {
                    Label(creationError, systemImage: "exclamationmark.triangle.fill")
                        .font(.wwCaption)
                        .foregroundStyle(Color.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                if step > 0 {
                    Button(backTitle) {
                        dismissNameKeyboard()
                        withAnimation { step -= 1 }
                    }
                    .foregroundStyle(Color.ironTextSecondary)
                }
            }
            .padding(.top, Spacing.lg)
            .padding(.bottom, Spacing.lg)
        }
        .scrollDismissesKeyboard(.never)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button(step == 2 ? finishTitle : continueTitle) {
                performPrimaryAction()
            }
            .buttonStyle(PrimarySportButtonStyle())
            .disabled(isCreatingProfile || (step == 0 && trimmedName.isEmpty))
            .padding(.horizontal)
            .padding(.vertical, Spacing.sm)
            .background(Color.ironBackground)
        }
        .onChange(of: step) { _, _ in dismissNameKeyboard() }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(keyboardDoneTitle) { dismissNameKeyboard() }
            }
        }
    }

    @ViewBuilder
    private var currentStep: some View {
        switch step {
        case 0:
            identityStep
        case 1:
            scheduleStep
        default:
            reviewStep
        }
    }

    private var identityStep: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(welcomeTitle).font(.wwDisplay)
            Text(welcomeSubtitle)
                .font(.wwBody)
                .foregroundStyle(Color.ironTextSecondary)

            TextField(nameTitle, text: $name)
                .textFieldStyle(.roundedBorder)
                .textContentType(.givenName)
                .focused($isNameFocused)
                .submitLabel(.next)
                .onSubmit { advanceFromIdentity() }

            Picker(goalTitle, selection: $goal) {
                ForEach(PrimaryGoal.allCases) { value in
                    Text(value.displayName).tag(value)
                }
            }

            Picker(experienceTitle, selection: $experience) {
                ForEach(ExperienceLevel.allCases) { value in
                    Text(value.displayName).tag(value)
                }
            }
        }
        .padding(.horizontal, Spacing.lg)
    }

    private var scheduleStep: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(scheduleTitle).font(.wwDisplay)
            Text(scheduleSubtitle)
                .font(.wwBody)
                .foregroundStyle(Color.ironTextSecondary)

            Stepper(daysTitle(diasLabel(daysPerWeek)), value: $daysPerWeek, in: 1...7)

            Picker(durationTitle, selection: $durationMinutes) {
                Text("30 min").tag(30)
                Text("45 min").tag(45)
                Text("60 min").tag(60)
                Text("75 min").tag(75)
            }

            Text(equipmentTitle).font(.wwHeadline)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.sm) {
                ForEach(EquipmentType.allCases) { item in
                    Button {
                        toggleEquipment(item)
                    } label: {
                        HStack {
                            Image(systemName: equipment.contains(item) ? "checkmark.circle.fill" : "circle")
                            Text(item.displayName)
                                .lineLimit(1)
                        }
                        .font(.wwCaption)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .foregroundStyle(equipment.contains(item) ? Color.ironBackground : Color.ironTextPrimary)
                        .background(equipment.contains(item) ? Color.ironAccent : Color.ironCard)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, Spacing.lg)
    }

    private var reviewStep: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(reviewTitle).font(.wwDisplay)
            Text(reviewSubtitle)
                .font(.wwBody)
                .foregroundStyle(Color.ironTextSecondary)

            VStack(alignment: .leading, spacing: Spacing.sm) {
                Label(goal.displayName, systemImage: "target")
                Label(experience.displayName, systemImage: "chart.line.uptrend.xyaxis")
                Label(daysTitle(diasLabel(daysPerWeek)), systemImage: "calendar")
                Label(durationValueTitle, systemImage: "timer")
                Label(equipment.map(\.displayName).sorted().joined(separator: ", "), systemImage: "dumbbell")
            }
            .font(.wwBody)
            .ironCard()
        }
        .padding(.horizontal, Spacing.lg)
    }

    private func toggleEquipment(_ item: EquipmentType) {
        if equipment.contains(item), equipment.count > 1 {
            equipment.remove(item)
        } else {
            equipment.insert(item)
        }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func dismissNameKeyboard() {
        isNameFocused = false
    }

    private func performPrimaryAction() {
        dismissNameKeyboard()
        if step == 2 {
            createProfile()
        } else if step == 0 {
            advanceFromIdentity()
        } else {
            withAnimation { step += 1 }
        }
    }

    private func advanceFromIdentity() {
        guard !trimmedName.isEmpty else {
            isNameFocused = true
            return
        }
        dismissNameKeyboard()
        withAnimation { step = 1 }
    }

    private func createProfile() {
        guard !isCreatingProfile else { return }
        isCreatingProfile = true
        creationError = nil

        let profile = UserProfile(
            name: trimmedName,
            age: 0,
            weightKg: 0,
            heightCm: 0,
            experienceLevel: experience,
            primaryGoal: goal,
            workoutDaysPerWeek: daysPerWeek,
            workoutDurationMinutes: durationMinutes,
            preferredEquipment: Array(equipment)
        )
        modelContext.insert(profile)
        profile.activate(WorkoutGeneratorService.generateRoutine(for: profile, catalog: catalog), in: modelContext)

        do {
            try modelContext.save()
            onComplete(profile)
        } catch {
            modelContext.rollback()
            isCreatingProfile = false
            creationError = creationErrorTitle
        }
    }

    private func localized(_ key: String, _ fallback: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: AppLanguage.current.bundle, value: fallback, comment: "")
    }

    private var welcomeTitle: String { localized("onboarding.welcome.title", "Tu entrenamiento, con intención.") }
    private var welcomeSubtitle: String { localized("onboarding.welcome.subtitle", "Cuéntanos lo esencial y prepararemos tu primera semana.") }
    private var nameTitle: String { localized("onboarding.name", "¿Cómo te llamas?") }
    private var goalTitle: String { localized("onboarding.goal", "Objetivo principal") }
    private var experienceTitle: String { localized("onboarding.experience", "Experiencia") }
    private var scheduleTitle: String { localized("onboarding.schedule.title", "Diseña tu semana") }
    private var scheduleSubtitle: String { localized("onboarding.schedule.subtitle", "Puedes cambiar todo esto cuando quieras.") }
    private var equipmentTitle: String { localized("onboarding.equipment", "Equipo disponible") }
    private var durationTitle: String { localized("onboarding.duration", "Duración por sesión") }
    private func daysTitle(_ days: String) -> String {
        String(
            format: localized("onboarding.days", "Entrenar %@ por semana"),
            locale: AppLanguage.current.locale,
            days
        )
    }
    private var durationValueTitle: String {
        String(
            format: localized("onboarding.duration_value", "%lld min por sesión"),
            locale: AppLanguage.current.locale,
            durationMinutes
        )
    }
    private var reviewTitle: String { localized("onboarding.review.title", "Tu primera rutina") }
    private var reviewSubtitle: String { localized("onboarding.review.subtitle", "La ajustaremos a tu progreso después de cada sesión.") }
    private var continueTitle: String { localized("onboarding.continue", "Continuar") }
    private var backTitle: String { localized("onboarding.back", "Atrás") }
    private var finishTitle: String { localized("onboarding.finish", "Crear mi rutina") }
    private var keyboardDoneTitle: String { localized("onboarding.keyboard_done", "Listo") }
    private var creationErrorTitle: String { localized("onboarding.creation_error", "No pudimos crear tu perfil. Inténtalo de nuevo.") }
}
