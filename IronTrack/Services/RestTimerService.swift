import Foundation
import Observation
import UIKit
import UserNotifications

@MainActor
@Observable
final class RestTimerService {
    var remainingSeconds: Int = 0
    var totalSeconds: Int = 90
    var isRunning: Bool = false
    var activeExerciseName: String = ""

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return max(0, min(1, Double(remainingSeconds) / Double(totalSeconds)))
    }

    var formattedTime: String {
        let clamped = max(0, remainingSeconds)
        let minutes = clamped / 60
        let seconds = clamped % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private var timerTask: Task<Void, Never>?
    private var endDate: Date?
    private let notificationIdentifier = "com.irontrack.restTimerComplete"

    func start(seconds: Int, exerciseName: String = "") {
        let clamped = max(0, seconds)
        cancelTimerTask()
        cancelNotification()

        activeExerciseName = exerciseName
        totalSeconds = max(1, clamped)
        remainingSeconds = clamped

        guard clamped > 0 else {
            isRunning = false
            endDate = nil
            return
        }

        requestAuthorizationIfNeeded()
        isRunning = true
        endDate = Date().addingTimeInterval(TimeInterval(clamped))
        scheduleNotification(in: clamped, exerciseName: exerciseName)

        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()

        startCountdownLoop()
    }

    func adjust(by delta: Int) {
        let updated = max(0, remainingSeconds + delta)
        remainingSeconds = updated

        if updated > totalSeconds {
            totalSeconds = updated
        }

        let generator = UIImpactFeedbackGenerator(style: .soft)
        generator.impactOccurred()

        if updated == 0 {
            if isRunning {
                completeTimer()
            } else {
                stop()
            }
            return
        }

        if isRunning {
            endDate = Date().addingTimeInterval(TimeInterval(updated))
            cancelNotification()
            scheduleNotification(in: updated, exerciseName: activeExerciseName)
        }
    }

    func pause() {
        guard isRunning else { return }
        if let endDate {
            remainingSeconds = max(0, Int(ceil(endDate.timeIntervalSinceNow)))
        }
        isRunning = false
        endDate = nil
        cancelTimerTask()
        cancelNotification()
    }

    func resume() {
        guard !isRunning, remainingSeconds > 0 else { return }
        isRunning = true
        endDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
        scheduleNotification(in: remainingSeconds, exerciseName: activeExerciseName)
        startCountdownLoop()
    }

    func stop() {
        isRunning = false
        endDate = nil
        remainingSeconds = 0
        cancelTimerTask()
        cancelNotification()
    }

    func requestAuthorizationIfNeeded() {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .notDetermined else { return }
            center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
        }
    }

    private func startCountdownLoop() {
        cancelTimerTask()
        timerTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .milliseconds(500))
                } catch {
                    return
                }
                guard let self, self.isRunning else { return }

                let remaining: Int
                if let endDate = self.endDate {
                    remaining = max(0, Int(ceil(endDate.timeIntervalSinceNow)))
                } else {
                    remaining = max(0, self.remainingSeconds - 1)
                }

                if remaining != self.remainingSeconds {
                    self.remainingSeconds = remaining
                }

                if remaining <= 0 {
                    self.completeTimer()
                    return
                }
            }
        }
    }

    private func completeTimer() {
        isRunning = false
        endDate = nil
        remainingSeconds = 0
        cancelTimerTask()
        cancelNotification()

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    private func cancelTimerTask() {
        timerTask?.cancel()
        timerTask = nil
    }

    private func scheduleNotification(in seconds: Int, exerciseName: String) {
        guard seconds > 0 else { return }
        let content = UNMutableNotificationContent()
        content.title = "Repos terminé"
        content.body = exerciseName.isEmpty
            ? "C'est l'heure de la prochaine série !"
            : "Prochaine série : \(exerciseName)"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(seconds),
            repeats: false
        )
        let request = UNNotificationRequest(
            identifier: notificationIdentifier,
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request) { _ in }
    }

    private func cancelNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [notificationIdentifier]
        )
    }
}
