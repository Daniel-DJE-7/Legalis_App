//
//  MyAccountClientCoordinator.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 8/9/26.
//

import UIKit

@MainActor
class MyAccountClientCoordinator: Coordinator {

    var navigationController: UINavigationController?

    weak var parentCoordinator: MainClientTabBarCoordinator?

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

        guard let myAccountVC = navigationController?
            .viewControllers.first as? ClientMyAccountViewController else {

            print("No se encontró la pantalla de perfil")

            return
        }

        myAccountVC.coordinator = self

        myAccountVC.configure(userID: userID)
    }

    // MARK: - CAMBIAR PERFIL

    func switchProfile(userId: Int) {

        parentCoordinator?
            .parentCoordinator?
            .switchProfile(userId: userId)
    }

    // MARK: - CREAR SEGUNDO PERFIL

    func createProfile(
        accountType: String,
        from viewController: UIViewController
    ) {

        parentCoordinator?
            .parentCoordinator?
            .confirmSecondaryProfileCreation(
                accountType: accountType,
                from: viewController
            )
    }

    // MARK: - CERRAR SESIÓN GLOBAL

    func logout() {

        parentCoordinator?
            .parentCoordinator?
            .logout()
    }
}
