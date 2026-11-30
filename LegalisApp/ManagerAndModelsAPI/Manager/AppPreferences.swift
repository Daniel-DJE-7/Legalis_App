//
//  AppPreferences.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 30/11/26.
//

import Foundation

enum AppPreferences {

    // MARK: - KEYS
    private static let registeredAccountKey = "hasRegisteredAccount"

    // MARK: - ESTADO DE REGISTRO
    static var hasRegisteredAccount: Bool {
        get {UserDefaults.standard.bool(forKey: registeredAccountKey)}

        set {UserDefaults.standard.set(newValue, forKey: registeredAccountKey)}
    }

    // MARK: - REGISTRO EXITOSO
    static func markAccountAsRegistered() {
        hasRegisteredAccount = true
    }

    // MARK: - ELIMINACIÓN DEFINITIVA DE LA CUENTA
    static func resetRegistration() {
        UserDefaults.standard.removeObject(
            forKey: registeredAccountKey
        )
    }

}


