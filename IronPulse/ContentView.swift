import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \UserProfile.createdAt) private var profiles: [UserProfile]

    private let healthImporter = HealthKitProfileImporter()

    @State private var selectedProfile: UserProfile?
    @State private var isCreatingProfile = false

    var body: some View {
        // MainTabView aloja su propio NavigationStack por tab: si se empuja
        // como destino DENTRO de otro NavigationStack (el de esta lista),
        // quedan anidados y el boton "atras" de cualquier pantalla interna
        // siempre vuelve a esta lista en vez de a la pantalla anterior. Por
        // eso se intercambia la raiz completa en vez de usar NavigationLink.
        if profiles.isEmpty {
            OnboardingView { profile in
                selectedProfile = profile
            }
            .tint(Color.ironAccent)
        } else if let selectedProfile, profiles.contains(where: { $0.id == selectedProfile.id }) {
            MainTabView(
                profile: selectedProfile,
                healthImporter: healthImporter,
                onSwitchProfile: { self.selectedProfile = nil }
            )
            .tint(Color.ironAccent)
        } else {
            NavigationStack {
                List {
                    Section("Perfiles") {
                        if profiles.isEmpty {
                            ContentUnavailableView(
                                "Sin perfiles",
                                systemImage: "person.crop.circle.badge.plus",
                                description: Text("Crea un perfil para generar rutinas y registrar progreso.")
                            )
                            .listRowBackground(Color.clear)
                        } else {
                            ForEach(profiles) { profile in
                                Button {
                                    selectedProfile = profile
                                } label: {
                                    ProfileRow(profile: profile)
                                }
                                .buttonStyle(.plain)
                                .listRowBackground(Color.ironCard)
                            }
                            .onDelete(perform: deleteProfiles)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Color.ironBackground)
                .navigationTitle("Iron Pulse")
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button { isCreatingProfile = true } label: {
                            Label("Nuevo perfil", systemImage: "plus")
                        }
                    }
                }
            }
            .tint(Color.ironAccent)
            .sheet(isPresented: $isCreatingProfile) {
                OnboardingView { profile in
                    isCreatingProfile = false
                    selectedProfile = profile
                }
            }
        }
    }

    private func deleteProfiles(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(profiles[index])
            }
        }
    }
}

private struct ProfileRow: View {
    let profile: UserProfile

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(profile.name)
                .font(.wwTitle3)

            Text("\(profile.experienceLevel.displayName) • \(profile.primaryGoal.displayName) • \(diasLabel(profile.workoutDaysPerWeek))/semana")
                .font(.wwBody)
                .foregroundStyle(Color.ironTextSecondary)
        }
        .padding(.vertical, 4)
    }
}

struct ProfileDetailView: View {
    private enum ProfileInput: Hashable {
        case name
        case heightCentimeters
        case heightFeet
        case heightInches
        case weight
        case trainingNotes
    }

    @Environment(\.modelContext) private var modelContext
    @Bindable var profile: UserProfile
    let healthImporter: HealthKitProfileImporter
    var onSwitchProfile: (() -> Void)? = nil

    @State private var isImportingHealthData = false
    @State private var healthImportMessage: String?
    @State private var exportItem: ExportItem?
    @State private var profileSaveError: String?
    @State private var heightCmText = ""
    @State private var heightFeetText = ""
    @State private var heightInchesText = ""
    @State private var weightText = ""
    @FocusState private var focusedInput: ProfileInput?
    @AppStorage("appLanguage") private var appLanguageRaw: String = AppLanguage.current.rawValue
    @AppStorage("unitSystem") private var unitSystemRaw: String = UnitSystem.metric.rawValue
    @AppStorage("appearancePreference") private var appearanceRaw: String = AppearancePreference.system.rawValue
    @AppStorage("workoutRemindersEnabled") private var workoutRemindersEnabled = false

    private var unitSystem: UnitSystem {
        UnitSystem(rawValue: unitSystemRaw) ?? .metric
    }

    var body: some View {
        Form {
            Section {
                HStack {
                    Spacer()
                    EditableAvatarView(profile: profile, size: 72)
                    Spacer()
                }
            }

            Section("Perfil") {
                TextField("Nombre", text: $profile.name)
                    .focused($focusedInput, equals: .name)

                Picker("Nivel", selection: $profile.experienceLevel) {
                    ForEach(ExperienceLevel.allCases) { level in
                        Text(level.displayName).tag(level)
                    }
                }

                Picker("Objetivo", selection: $profile.primaryGoal) {
                    ForEach(PrimaryGoal.allCases) { goal in
                        Text(goal.displayName).tag(goal)
                    }
                }

                VStack(alignment: .leading) {
                    Text(daysPerWeekSliderLabel(profile.workoutDaysPerWeek))
                        .font(.wwBody)
                    Slider(
                        value: Binding(
                            get: { Double(profile.workoutDaysPerWeek) },
                            set: { profile.workoutDaysPerWeek = Int($0.rounded()) }
                        ),
                        in: 1...7,
                        step: 1
                    )
                    .tint(Color.ironAccent)
                }
            }

            Section("Datos fisicos") {
                Stepper("\(profile.age) anos", value: $profile.age, in: 14...99)

                Picker(sexLabel, selection: $profile.biologicalSex) {
                    ForEach(BiologicalSex.allCases) { sex in
                        Text(sex.displayName).tag(sex)
                    }
                }

                heightField
                weightField
            }

            Section(trainingPreferencesTitle) {
                Picker(sessionDurationTitle, selection: $profile.workoutDurationMinutes) {
                    Text("30 min").tag(30)
                    Text("45 min").tag(45)
                    Text("60 min").tag(60)
                    Text("75 min").tag(75)
                }

                ForEach(EquipmentType.allCases) { equipment in
                    Toggle(equipment.displayName, isOn: equipmentBinding(for: equipment))
                }

                TextField(trainingNotesTitle, text: $profile.trainingNotes, axis: .vertical)
                    .lineLimit(2...4)
                    .focused($focusedInput, equals: .trainingNotes)
            }

            Section("Salud") {
                Button {
                    importHealthData()
                } label: {
                    if isImportingHealthData {
                        ProgressView()
                    } else {
                        Label("Importar datos de Salud", systemImage: "heart.text.square")
                    }
                }
                .disabled(isImportingHealthData)

                if let healthImportMessage {
                    Text(healthImportMessage)
                        .font(.wwCaption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Ajustes") {
                Picker("Idioma", selection: $appLanguageRaw) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.displayName).tag(language.rawValue)
                    }
                }

                Picker(unitSystemLabel, selection: $unitSystemRaw) {
                    ForEach(UnitSystem.allCases) { system in
                        Text(system.displayName).tag(system.rawValue)
                    }
                }

                Picker(appearanceLabel, selection: $appearanceRaw) {
                    ForEach(AppearancePreference.allCases) { appearance in
                        Text(appearance.displayName).tag(appearance.rawValue)
                    }
                }

                Toggle(remindersTitle, isOn: $workoutRemindersEnabled)
                    .onChange(of: workoutRemindersEnabled) { _, enabled in
                        Task {
                            await WorkoutReminderScheduler.update(for: profile.activeRoutine, enabled: enabled)
                        }
                    }
            }

            Section(dataTitle) {
                Button(exportTitle) {
                    guard let url = try? WorkoutExportService.makeCSV(for: profile) else { return }
                    exportItem = ExportItem(url: url)
                }
            }

            if let onSwitchProfile {
                Section {
                    Button(switchProfileLabel, action: onSwitchProfile)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: focusedInput) { oldValue, newValue in
            if oldValue != newValue {
                commit(input: oldValue)
            }
        }
        .onChange(of: unitSystemRaw) { _, _ in
            refreshNumericDrafts()
        }
        .onAppear { refreshNumericDrafts() }
        .onDisappear { finishEditingProfile() }
        .navigationTitle(profile.name)
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
        .sheet(item: $exportItem) { item in
            ShareSheet(items: [item.url])
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if focusedInput != nil {
                Button(profileKeyboardDoneTitle) {
                    finishEditingProfile()
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.ironAccent)
                .padding(.horizontal)
                .padding(.vertical, Spacing.sm)
                .frame(maxWidth: .infinity)
                .background(Color.ironBackground)
            }
        }
        .alert(profileSaveErrorTitle, isPresented: Binding(
            get: { profileSaveError != nil },
            set: { if !$0 { profileSaveError = nil } }
        )) {
            Button(profileSaveErrorDismissTitle, role: .cancel) {
                profileSaveError = nil
            }
        } message: {
            Text(profileSaveError ?? "")
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(profileKeyboardDoneTitle) {
                    finishEditingProfile()
                }
            }
        }
    }

    private func finishEditingProfile() {
        commit(input: focusedInput)
        focusedInput = nil
        persistProfile()
    }

    private func commit(input: ProfileInput?) {
        switch input {
        case .heightCentimeters:
            commitMetricHeight()
        case .heightFeet, .heightInches:
            commitImperialHeight()
        case .weight:
            commitWeight()
        default:
            persistProfile()
        }
    }

    private func persistProfile() {
        guard modelContext.hasChanges else { return }
        do {
            try modelContext.save()
        } catch {
            profileSaveError = profileSaveErrorMessage
        }
    }

    private func importHealthData() {
        // Confirma cualquier valor que la persona estaba escribiendo antes de
        // aplicar los datos solicitados desde Salud.
        finishEditingProfile()
        isImportingHealthData = true
        healthImportMessage = nil

        Task {
            do {
                try await healthImporter.requestAuthorization()
                let snapshot = try await healthImporter.makeSnapshot(for: profile)
                // Los TextField numericos usan borradores para no modificar el
                // valor mientras se escribe. Al importar, sincronizamos esos
                // borradores con el perfil que Salud acaba de actualizar.
                refreshNumericDrafts()
                _ = try await healthImporter.syncWorkouts(for: profile, in: modelContext)
                modelContext.insert(snapshot)
                try modelContext.save()
                healthImporter.observeWorkouts(onChange: {})
                healthImportMessage = String(localized: "health_import.success", defaultValue: "Datos importados desde Salud.", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
            } catch {
                healthImportMessage = error.localizedDescription
            }

            isImportingHealthData = false
        }
    }

    private func daysPerWeekSliderLabel(_ count: Int) -> String {
        if count == 1 {
            return String(localized: "profile.days_per_week_slider.singular", defaultValue: "\(count) dia por semana", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        } else {
            return String(localized: "profile.days_per_week_slider.plural", defaultValue: "\(count) dias por semana", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        }
    }

    private var sexLabel: String {
        String(localized: "profile.field_sex", defaultValue: "Sexo", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var heightLabel: String {
        String(localized: "profile.field_height", defaultValue: "Altura", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var weightLabel: String {
        String(localized: "profile.field_weight", defaultValue: "Peso", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var unitSystemLabel: String {
        String(localized: "profile.unit_system_label", defaultValue: "Sistema de unidades", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var appearanceLabel: String {
        String(localized: "profile.appearance_label", defaultValue: "Apariencia", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var trainingPreferencesTitle: String {
        String(localized: "profile.training_preferences", defaultValue: "Preferencias de entrenamiento", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var sessionDurationTitle: String {
        String(localized: "profile.session_duration", defaultValue: "Duración por sesión", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var trainingNotesTitle: String {
        String(localized: "profile.training_notes", defaultValue: "Notas o restricciones", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var remindersTitle: String {
        String(localized: "profile.workout_reminders", defaultValue: "Recordatorios de entrenamiento", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var dataTitle: String {
        String(localized: "profile.data", defaultValue: "Tus datos", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var exportTitle: String {
        String(localized: "profile.export", defaultValue: "Exportar historial CSV", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private func equipmentBinding(for equipment: EquipmentType) -> Binding<Bool> {
        Binding(
            get: { profile.preferredEquipment.contains(equipment) },
            set: { isSelected in
                if isSelected {
                    if !profile.preferredEquipment.contains(equipment) {
                        profile.preferredEquipment.append(equipment)
                    }
                } else if profile.preferredEquipment.count > 1 {
                    profile.preferredEquipment.removeAll { $0 == equipment }
                }
            }
        )
    }

    private var switchProfileLabel: String {
        String(localized: "profile.switch_profile", defaultValue: "Cambiar de perfil", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var profileKeyboardDoneTitle: String {
        String(localized: "profile.keyboard_done", defaultValue: "Listo", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var profileSaveErrorTitle: String {
        String(localized: "profile.save_error.title", defaultValue: "No se pudieron guardar los cambios", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var profileSaveErrorMessage: String {
        String(localized: "profile.save_error.message", defaultValue: "Inténtalo de nuevo.", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var profileSaveErrorDismissTitle: String {
        String(localized: "profile.save_error.dismiss", defaultValue: "Entendido", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private func clampedHeight(_ cm: Double) -> Double { min(max(cm, 100), 250) }
    private func clampedWeight(_ kg: Double) -> Double { min(max(kg, 30), 300) }

    private func numericValue(from text: String) -> Double? {
        Double(text.replacingOccurrences(of: ",", with: "."))
    }

    private func displayValue(_ value: Double, maximumFractionDigits: Int = 1) -> String {
        guard value > 0 else { return "" }
        return value.formatted(.number.precision(.fractionLength(0...maximumFractionDigits)))
    }

    private func refreshNumericDrafts() {
        heightCmText = displayValue(profile.heightCm, maximumFractionDigits: 0)
        let height = UnitSystem.cmToFeetInches(profile.heightCm)
        heightFeetText = height.feet > 0 ? String(height.feet) : ""
        heightInchesText = height.inches > 0 ? String(height.inches) : ""
        let displayedWeight = unitSystem == .metric ? profile.weightKg : UnitSystem.kgToLbs(profile.weightKg)
        weightText = displayValue(displayedWeight)
    }

    private func commitMetricHeight() {
        guard let height = numericValue(from: heightCmText) else {
            refreshNumericDrafts()
            return
        }
        profile.heightCm = clampedHeight(height)
        heightCmText = displayValue(profile.heightCm, maximumFractionDigits: 0)
        persistProfile()
    }

    private func commitImperialHeight() {
        let current = UnitSystem.cmToFeetInches(profile.heightCm)
        let feet = Int(heightFeetText) ?? current.feet
        let inches = Int(heightInchesText) ?? current.inches
        guard feet > 0 || inches > 0 else {
            refreshNumericDrafts()
            return
        }
        profile.heightCm = clampedHeight(UnitSystem.feetInchesToCm(feet: feet, inches: inches))
        let normalized = UnitSystem.cmToFeetInches(profile.heightCm)
        heightFeetText = String(normalized.feet)
        heightInchesText = String(normalized.inches)
        persistProfile()
    }

    private func commitWeight() {
        guard let weight = numericValue(from: weightText) else {
            refreshNumericDrafts()
            return
        }
        let kilograms = unitSystem == .metric ? weight : UnitSystem.lbsToKg(weight)
        profile.weightKg = clampedWeight(kilograms)
        let displayedWeight = unitSystem == .metric ? profile.weightKg : UnitSystem.kgToLbs(profile.weightKg)
        weightText = displayValue(displayedWeight)
        persistProfile()
    }

    @ViewBuilder
    private var heightField: some View {
        switch unitSystem {
        case .metric:
            HStack {
                Text(heightLabel)
                Spacer()
                TextField(heightLabel, text: $heightCmText)
                    .keyboardType(.decimalPad)
                    .focused($focusedInput, equals: .heightCentimeters)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 80)
                Text("cm").foregroundStyle(Color.ironTextSecondary)
            }
        case .imperial:
            HStack {
                Text(heightLabel)
                Spacer()
                TextField("ft", text: $heightFeetText)
                    .keyboardType(.numberPad)
                    .focused($focusedInput, equals: .heightFeet)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 40)
                Text("'").foregroundStyle(Color.ironTextSecondary)
                TextField("in", text: $heightInchesText)
                    .keyboardType(.numberPad)
                    .focused($focusedInput, equals: .heightInches)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 40)
                Text("\"").foregroundStyle(Color.ironTextSecondary)
            }
        }
    }

    private var weightField: some View {
        HStack {
            Text(weightLabel)
            Spacer()
            TextField(weightLabel, text: $weightText)
                .keyboardType(.decimalPad)
                .focused($focusedInput, equals: .weight)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
            Text(unitSystem == .metric ? "kg" : "lbs").foregroundStyle(Color.ironTextSecondary)
        }
    }
}

private struct ExportItem: Identifiable {
    let url: URL
    var id: URL { url }
}

#Preview {
    ContentView()
        .modelContainer(for: [
            UserProfile.self,
            HealthSnapshot.self,
            HealthWorkout.self,
            Exercise.self,
            WorkoutRoutine.self,
            RoutineDay.self,
            RoutineExercise.self,
            WorkoutLog.self,
            SetLog.self,
        ], inMemory: true)
}
