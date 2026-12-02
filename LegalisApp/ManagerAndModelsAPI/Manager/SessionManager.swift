//
//  SessionManager.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 25/11/26.
//

import Foundation

@MainActor
final class SessionManager {

    static let shared = SessionManager()

    private init() {}

    // MARK: - CUENTA AUTENTICADA

    private(set) var accountId: Int?

    private(set) var primaryAccountType: String?

    private(set) var primaryUserId: Int?

    private(set) var sessionIdentifier = UUID()

    // MARK: - PERFILES AUTENTICADOS

    private(set) var profiles: [AuthenticatedProfileModel] = []

    private(set) var activeProfile: AuthenticatedProfileModel?

    // MARK: - USUARIO ACTUAL

    var currentUser: UserModel? {

        activeProfile?.user
    }

    var accessToken: String? {

        activeProfile?.accessToken
    }

    // MARK: - IDENTIFICADORES DEL PERFIL ACTIVO

    var clientId: Int? {

        guard let user = currentUser,
              user.accountType == "client" else {

            return nil
        }

        return user.id
    }

    var lawyerId: Int? {

        guard let user = currentUser,
              user.accountType == "lawyer" else {

            return nil
        }

        return user.id
    }

    // MARK: - ESTADO DE LA SESIÓN

    var isAuthenticated: Bool {

        accountId != nil && activeProfile != nil
    }

    var hasMultipleProfiles: Bool {

        profiles.count > 1
    }

    // MARK: - PERFIL PRINCIPAL

    var primaryProfile: AuthenticatedProfileModel? {

        guard let primaryUserId = primaryUserId else {

            return nil
        }

        return profiles.first {

            $0.user.id == primaryUserId
        }
    }

    var isPrimaryProfileActive: Bool {

        guard let currentUser = currentUser,
              let primaryUserId = primaryUserId else {

            return false
        }

        return currentUser.id == primaryUserId
    }

    // MARK: - TIPO DE PERFIL DISPONIBLE PARA CREAR

    var availableProfileType: String? {

        guard isAuthenticated,
              let currentUser = currentUser else {

            return nil
        }

        let accountType: String

        switch currentUser.accountType {

        case "client":

            accountType = "lawyer"

        case "lawyer":

            accountType = "client"

        default:

            return nil
        }

        let alreadyExists = profiles.contains {

            $0.user.accountType == accountType
        }

        return alreadyExists ? nil : accountType
    }

    // MARK: - INICIAR SESIÓN

    @discardableResult
    func startSession(
        with response: LoginResponseModel
    ) -> Bool {

        // Limpiar cualquier sesión anterior

        logout()

        // Obtener únicamente los perfiles activos

        let availableProfiles = response.profiles.filter {

            $0.user.isActive
        }

        // Identificar el perfil principal

        guard let principalProfile = availableProfiles.first(
            where: {

                $0.user.id == response.primaryUserId &&
                $0.user.accountType == response.primaryAccountType
            }
        ) else {

            return false
        }

        // Guardar los datos de la cuenta

        accountId = response.idAccount

        primaryAccountType = response.primaryAccountType

        primaryUserId = response.primaryUserId

        // Guardar todos los perfiles autenticados

        profiles = availableProfiles

        // Activar automáticamente el perfil principal

        activeProfile = principalProfile

        return true
    }

    // MARK: - AGREGAR SEGUNDO PERFIL

    @discardableResult
    func addProfile(
        _ profile: AuthenticatedProfileModel
    ) -> Bool {

        guard isAuthenticated,
              let currentUser = currentUser,
              let availableType = availableProfileType else {

            return false
        }

        // Validar los datos del nuevo perfil

        guard profile.user.isActive,
              profile.user.accountType == availableType,
              profile.user.email == currentUser.email,
              profile.user.identityCard == currentUser.identityCard,
              !profile.accessToken.isEmpty else {

            return false
        }

        // Evitar perfiles duplicados

        let alreadyExists = profiles.contains {

            $0.user.id == profile.user.id ||
            $0.user.accountType == profile.user.accountType
        }

        guard !alreadyExists else {

            return false
        }

        // Agregar el perfil sin modificar el principal

        profiles.append(profile)

        return true
    }

    // MARK: - CAMBIAR PERFIL

    @discardableResult
    func selectProfile(userId: Int) -> Bool {

        guard isAuthenticated else {

            return false
        }

        guard let profile = profiles.first(
            where: {

                $0.user.id == userId &&
                $0.user.isActive
            }
        ) else {

            return false
        }

        activeProfile = profile

        return true
    }

    // MARK: - CERRAR SESIÓN GLOBAL

    func logout() {

        activeProfile = nil

        profiles.removeAll()

        accountId = nil

        primaryAccountType = nil

        primaryUserId = nil

        sessionIdentifier = UUID()
    }
}
