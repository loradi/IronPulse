//
//  ContentView.swift
//  IronPulse Watch Watch App
//
//  Created by Diego on 2026-09-27.
//

import SwiftUI
import Combine

struct ContentView: View {
    @StateObject private var workout = WatchWorkoutManager.shared
    @State private var languageRefresh = 0

    var body: some View {
        let _ = languageRefresh
        NavigationStack {
            Group {
                switch workout.state {
                case .idle, .ended, .failed:
                    startView
                case .preparing, .running, .paused:
                    activeWorkoutView
                }
            }
            .navigationTitle(WatchCopy.text("Iron Pulse", "Iron Pulse", "Iron Pulse"))
            .navigationBarTitleDisplayMode(.inline)
        }
        .alert(
            WatchCopy.text("No se pudo iniciar", "Couldn’t start", "Impossible de démarrer"),
            isPresented: Binding(
                get: { workout.errorMessage != nil },
                set: { if !$0 { workout.clearError() } }
            )
        ) {
            Button(WatchCopy.text("Entendido", "OK", "OK"), role: .cancel) {
                workout.clearError()
            }
        } message: {
            Text(workout.errorMessage ?? "")
        }
        .onReceive(NotificationCenter.default.publisher(for: WatchLanguageSync.didUpdateLanguageNotification)) { _ in
            languageRefresh += 1
        }
        .onReceive(NotificationCenter.default.publisher(for: WatchLanguageSync.didUpdateRoutineNotification)) { notification in
            if let snapshot = notification.object as? [String: Any] { workout.applyRoutineSnapshot(snapshot) }
        }
    }

    private var startView: some View {
        ScrollView(.vertical) {
            VStack(spacing: 12) {
            Image(systemName: "figure.strengthtraining.traditional")
                .font(.system(size: 38, weight: .semibold))
                .foregroundStyle(.red)

            Text(WatchCopy.text("Entrenamiento de fuerza", "Strength workout", "Entraînement de force"))
                .font(.headline)
                .multilineTextAlignment(.center)

            Text(WatchCopy.text(
                "Tiempo, calorías y pulso se guardarán en Salud.",
                "Time, calories, and heart rate save to Health.",
                "Temps, calories et fréquence cardiaque sont enregistrés dans Santé."
            ))
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            if workout.routineActive {
                routineCard
            } else {
                Button {
                    Task { await workout.start() }
                } label: {
                    Label(WatchCopy.text("Iniciar entrenamiento", "Start workout", "Démarrer l’entraînement"), systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .disabled(workout.state == .preparing)
            }
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 12)
        }
        .focusable(true)
    }

    private var activeWorkoutView: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                VStack(spacing: 2) {
                    Text(WatchCopy.text("TIEMPO TOTAL", "TOTAL TIME", "TEMPS TOTAL"))
                        .font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    Text(workout.elapsedText)
                        .font(.system(size: 29, weight: .bold, design: .rounded)).monospacedDigit()
                }

                if workout.routineActive {
                    routineCard
                } else {
                    Text(WatchCopy.text("Abre una rutina en el iPhone para ver sus sets aquí.", "Open a routine on iPhone to see its sets here.", "Ouvrez une routine sur l’iPhone pour voir ses séries ici."))
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }

                HStack(spacing: 8) {
                    metric(value: workout.energyText, caption: WatchCopy.text("kcal", "kcal", "kcal"), symbol: "flame.fill", color: .orange)
                    metric(value: workout.heartRateText, caption: WatchCopy.text("ppm", "bpm", "bpm"), symbol: "heart.fill", color: .red)
                }

                Text(workout.state == .paused
                     ? WatchCopy.text("En pausa", "Paused", "En pause")
                     : WatchCopy.text("En curso", "In progress", "En cours"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)

                Button {
                    workout.togglePause()
                } label: {
                    Label(
                        workout.state == .paused
                        ? WatchCopy.text("Reanudar", "Resume", "Reprendre")
                        : WatchCopy.text("Pausar", "Pause", "Pause"),
                        systemImage: workout.state == .paused ? "play.fill" : "pause.fill"
                    )
                }
                .buttonStyle(.bordered)

                Button(role: .destructive) {
                    Task { await workout.finish() }
                } label: {
                    Label(WatchCopy.text("Finalizar entrenamiento", "Finish workout", "Terminer l’entraînement"), systemImage: "stop.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            }
            .padding(.horizontal, 3)
        }
        .focusable(true)
    }

    private var routineCard: some View {
        VStack(spacing: 7) {
            Text(workout.exerciseName).font(.headline).multilineTextAlignment(.center).lineLimit(2)
            Text("\(WatchCopy.text("Set", "Set", "Série")) \(workout.setNumber)/\(workout.setTotal) · \(workout.target)")
                .font(.caption).foregroundStyle(.secondary)

            if workout.routinePhase == "rest" {
                Text(WatchCopy.text("DESCANSO", "REST", "REPOS"))
                    .font(.caption2.weight(.bold)).foregroundStyle(.orange)
                Text(workout.restText).font(.system(size: 27, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(.orange)
                Button {
                    workout.sendRoutineCommand("skipRest")
                } label: {
                    Label(WatchCopy.text("Saltar descanso", "Skip rest", "Passer le repos"), systemImage: "forward.fill")
                }.buttonStyle(.borderedProminent).tint(.orange)
            } else if workout.routinePhase == "set" {
                Text(WatchCopy.text("SET EN CURSO", "SET IN PROGRESS", "SÉRIE EN COURS"))
                    .font(.caption2.weight(.bold)).foregroundStyle(.green)
                Button {
                    workout.sendRoutineCommand("finishSet")
                } label: {
                    Label(WatchCopy.text("Terminar set", "Finish set", "Terminer la série"), systemImage: "checkmark.circle.fill")
                }.buttonStyle(.borderedProminent).tint(.green)
            } else {
                Button {
                    Task { await workout.start() }
                    workout.sendRoutineCommand("startSet")
                } label: {
                    Label(WatchCopy.text("Empezar set", "Start set", "Démarrer la série"), systemImage: "play.fill")
                }.buttonStyle(.borderedProminent).tint(.green)
            }
        }
        .padding(8)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func metric(value: String, caption: String, symbol: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Label(value, systemImage: symbol)
                .font(.headline.monospacedDigit())
                .foregroundStyle(color)
            Text(caption)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
