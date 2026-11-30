//
//  ProfileLawyerCoordinator.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 10/9/26.
//

import UIKit

@MainActor
class ProfileLawyerCoordinator: Coordinator {

    var navigationController: UINavigationController?

    weak var parentCoordinator: MainLawyerTabBarCoordinator?

    let userID: Int

    init(
        navigationController: UINavigationController? = nil,
        userID: Int
    ) {

        self.navigationController = navigationController
        self.userID = userID

    }

    // MARK: - START

    func start() {

        guard let profileVC = navigationController?
            .viewControllers.first as? MyAccountLawyerTableViewController else {

            print("No se encontró la pantalla de perfil")

            return

        }

        profileVC.coordinator = self

        profileVC.configure(userID: userID)

    }

    // MARK: - CAMBIAR PERFIL

    func switchProfile(userId: Int) {

        parentCoordinator?
            .parentCoordinator?
            .switchProfile(userId: userId)

    }

    // MARK: - CERRAR SESIÓN GLOBAL

    func logout() {

        parentCoordinator?
            .parentCoordinator?
            .logout()

    }

}
