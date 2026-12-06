import SwiftData
import SwiftUI

struct RoutineBuilderView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let profile: UserProfile
    private let routineToEdit: WorkoutRoutine?

    @State private var splitType: SplitType
    @State private var dayCount: Int
    @State private var draftDays: [DraftDay]
    @State private var pickerTarget: PickerTarget?

    struct DraftDay: Identifiable {
        let id = UUID()
        var slot: DaySlot
        var weekday: Weekday
        var items: [DraftItem] = []

        var allowedMuscleGroups: Set<MuscleGroup>? {
            slot == .fullBody ? nil : Set(slot.muscleGroups)
        }
    }

    struct DraftItem: Identifiable {
        let id = UUID()
        var exercise: Exercise
        var sets: Int
        var repsMin: Int
        var repsMax: Int
        var restSeconds: Int
    }

    init(profile: UserProfile, routineToEdit: WorkoutRoutine? = nil) {
        self.profile = profile
        self.routineToEdit = routineToEdit

        let split = routineToEdit?.splitType ?? WorkoutGeneratorService.splitType(for: profile.workoutDaysPerWeek)
        let count = max(1, routineToEdit?.days.count ?? profile.workoutDaysPerWeek)
        _splitType = State(initialValue: split)
        _dayCount = State(initialValue: count)
        _draftDays = State(initialValue: Self.makeDraftDays(routine: routineToEdit, split: split, count: count))
    }

    private static func makeDraftDays(routine: WorkoutRoutine?, split: SplitType, count: Int) -> [DraftDay] {
        let templates = WorkoutGeneratorService.dayTemplates(split: split, dayCount: count)
        let weekdays = WorkoutGeneratorService.weekdaysForCount(count)
        let existingDays = routine?.days.sorted { $0.dayNumber < $1.dayNumber } ?? []

        return templates.enumerated().map { index, template in
            guard existingDays.indices.contains(index) else {
                return DraftDay(slot: template.slot, weekday: weekdays[index])
            }

            let existing = existingDays[index]
            let inferredSlot = DaySlot.allCases.first { $0.displayName == existing.title } ?? template.slot
            return DraftDay(
                slot: inferredSlot,
                weekday: existing.weekday,
                items: existing.exercises
                    .sorted { $0.orderIndex < $1.orderIndex }
                    .map {
                        DraftItem(
                            exercise: $0.exercise,
                            sets: $0.targetSets,
                            repsMin: $0.targetRepsMin,
                            repsMax: $0.targetRepsMax,
                            restSeconds: $0.restSeconds
                        )
                    }
            )
        }
    }

    private var isEditing: Bool { routineToEdit != nil }
    private var totalExercises: Int { draftDays.reduce(0) { $0 + $1.items.count } }

    var body: some View {
        Form {
            Section("Estructura") {
                Picker("Split", selection: $splitType) {
                    ForEach(SplitType.allCases) { split in
                        Text(split.displayName).tag(split)
                    }
                }
                Stepper("\(diasLabel(dayCount)) por semana", value: $dayCount, in: 1...7)
            }
            .listRowBackground(Color.ironCard)

            ForEach(Array(draftDays.enumerated()), id: \.element.id) { dayIndex, day in
                Section("\(day.weekday.displayName) · \(day.slot.displayName)") {
                    Picker(weekdayPickerTitle, selection: $draftDays[dayIndex].weekday) {
                        ForEach(Weekday.allCases) { weekday in
                            Text(weekday.displayName)
                                .tag(weekday)
                                .disabled(isWeekdayUsedByAnotherDay(weekday, than: dayIndex))
                        }
                    }

                    Picker(focusPickerTitle, selection: $draftDays[dayIndex].slot) {
                        ForEach(DaySlot.allCases) { slot in
                            Text(slot.displayName).tag(slot)
                        }
                    }

                    ForEach(Array(day.items.enumerated()), id: \.element.id) { itemIndex, item in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(item.exercise.name).font(.wwTitle3)
                                Spacer()
                                Button(replaceExerciseTitle) {
                                    pickerTarget = .replace(dayIndex: dayIndex, itemIndex: itemIndex)
                                }
                                .foregroundStyle(Color.ironAccent)
                            }

                            Stepper("\(item.sets) series", value: $draftDays[dayIndex].items[itemIndex].sets, in: 1...10)
                            Stepper("Mínimo \(item.repsMin) reps", value: $draftDays[dayIndex].items[itemIndex].repsMin, in: 1...item.repsMax)
                            Stepper("Máximo \(item.repsMax) reps", value: $draftDays[dayIndex].items[itemIndex].repsMax, in: item.repsMin...30)
                            Stepper("\(item.restSeconds)s de descanso", value: $draftDays[dayIndex].items[itemIndex].restSeconds, in: 15...300, step: 5)
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        draftDays[dayIndex].items.remove(atOffsets: offsets)
                    }

                    Button("Agregar ejercicio") { pickerTarget = .add(dayIndex: dayIndex) }
                        .foregroundStyle(Color.ironAccent)
                }
                .listRowBackground(Color.ironCard)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.ironBackground)
        .navigationTitle(isEditing ? editRoutineTitle : "Rutina manual")
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Guardar", action: save).disabled(totalExercises == 0)
            }
        }
        .onChange(of: splitType) { _, newSplit in
            apply(split: newSplit)
        }
        .onChange(of: dayCount) { _, newCount in
            resize(to: newCount)
        }
        .sheet(item: $pickerTarget) { target in
            ExercisePickerSheet(
                excludedIDs: excludedIDs(for: target),
                allowedMuscleGroups: draftDays[target.dayIndex].allowedMuscleGroups
            ) { exercise in
                select(exercise, for: target)
            }
        }
    }

    private enum PickerTarget: Identifiable {
        case add(dayIndex: Int)
        case replace(dayIndex: Int, itemIndex: Int)

        var dayIndex: Int {
            switch self {
            case let .add(dayIndex), let .replace(dayIndex, _): dayIndex
            }
        }

        var id: String {
            switch self {
            case let .add(dayIndex): "add-\(dayIndex)"
            case let .replace(dayIndex, itemIndex): "replace-\(dayIndex)-\(itemIndex)"
            }
        }
    }

    private func isWeekdayUsedByAnotherDay(_ weekday: Weekday, than index: Int) -> Bool {
        draftDays.enumerated().contains { $0.offset != index && $0.element.weekday == weekday }
    }

    private func excludedIDs(for target: PickerTarget) -> Set<String> {
        let items = draftDays[target.dayIndex].items
        switch target {
        case .add:
            return Set(items.map(\.exercise.id))
        case let .replace(_, itemIndex):
            return Set(items.enumerated().compactMap { $0.offset == itemIndex ? nil : $0.element.exercise.id })
        }
    }

    private func select(_ exercise: Exercise, for target: PickerTarget) {
        switch target {
        case let .add(dayIndex):
            addExercise(exercise, toDay: dayIndex)
        case let .replace(dayIndex, itemIndex):
            draftDays[dayIndex].items[itemIndex].exercise = exercise
        }
    }

    private func addExercise(_ exercise: Exercise, toDay dayIndex: Int) {
        let plan = WorkoutGeneratorService.prescription(goal: profile.primaryGoal, level: profile.experienceLevel)
        draftDays[dayIndex].items.append(
            DraftItem(exercise: exercise, sets: plan.sets, repsMin: plan.repsMin, repsMax: plan.repsMax, restSeconds: plan.restSeconds)
        )
    }

    private func apply(split: SplitType) {
        let templates = WorkoutGeneratorService.dayTemplates(split: split, dayCount: dayCount)
        for index in draftDays.indices {
            draftDays[index].slot = templates[index].slot
        }
    }

    private func resize(to newCount: Int) {
        let templates = WorkoutGeneratorService.dayTemplates(split: splitType, dayCount: newCount)
        let weekdays = WorkoutGeneratorService.weekdaysForCount(newCount)
        if newCount < draftDays.count {
            draftDays = Array(draftDays.prefix(newCount))
        } else {
            for index in draftDays.count..<newCount {
                draftDays.append(DraftDay(slot: templates[index].slot, weekday: weekdays[index]))
            }
        }
    }

    private func save() {
        let routine = routineToEdit ?? WorkoutRoutine(
            name: WorkoutGeneratorService.manualRoutineName(split: splitType),
            splitType: splitType,
            isAutoGenerated: false,
            isActive: true
        )
        routine.splitType = splitType

        let newDays = draftDays.enumerated().compactMap { index, draft -> RoutineDay? in
            guard !draft.items.isEmpty else { return nil }
            let day = RoutineDay(dayNumber: index + 1, title: draft.slot.displayName, weekday: draft.weekday)
            day.exercises = draft.items.enumerated().map { position, item in
                RoutineExercise(
                    exercise: item.exercise,
                    targetSets: item.sets,
                    targetRepsMin: item.repsMin,
                    targetRepsMax: item.repsMax,
                    restSeconds: item.restSeconds,
                    orderIndex: position
                )
            }
            return day
        }

        for existingDay in routine.days {
            modelContext.delete(existingDay)
        }
        for day in newDays {
            modelContext.insert(day)
        }
        routine.days = newDays
        profile.workoutDaysPerWeek = newDays.count

        if routineToEdit == nil {
            profile.activate(routine, in: modelContext)
        } else {
            try? modelContext.save()
        }
        let remindersEnabled = UserDefaults.standard.bool(forKey: "workoutRemindersEnabled")
        Task {
            await WorkoutReminderScheduler.update(for: profile.activeRoutine, enabled: remindersEnabled)
        }
        dismiss()
    }

    private var weekdayPickerTitle: String {
        String(localized: "routine_builder.weekday", defaultValue: "Día", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var focusPickerTitle: String {
        String(localized: "routine_builder.focus", defaultValue: "Enfoque", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var replaceExerciseTitle: String {
        String(localized: "routine_builder.replace_exercise", defaultValue: "Reemplazar", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var editRoutineTitle: String {
        String(localized: "routine_builder.edit_title", defaultValue: "Editar rutina", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }
}
