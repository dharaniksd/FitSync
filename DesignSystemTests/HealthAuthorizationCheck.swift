// RunCodeSnippet in HealthKitManager.swift. Does not request or change permissions.
import Foundation
import Combine

@MainActor func verifyPermissionRefresh() {
    let manager = HealthKitManager()
    manager.refreshAuthorization()
    let initial = manager.isAuthorized
    var publications = 0
    let observer = manager.objectWillChange.sink { publications += 1 }
    defer { observer.cancel() }
    for _ in 0..<50 { manager.refreshAuthorization() }
    precondition(manager.isAuthorized == initial && publications == 0)
    print("PASS 50 unchanged permission refreshes produced no view invalidations")
}
verifyPermissionRefresh()
