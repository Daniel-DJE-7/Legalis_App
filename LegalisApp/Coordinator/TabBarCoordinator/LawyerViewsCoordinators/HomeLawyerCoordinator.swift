//
//  HomeLawyerCoordinator.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 10/9/26.
//

import UIKit

@MainActor
class HomeLawyerCoordinator: Coordinator {

    var navigationController: UINavigationController?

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

        guard let homeVC = navigationController?
            .viewControllers.first as? HomeLawyerViewController else {

            print("No se encontró HomeLawyerViewController")

            return
        }

        homeVC.userID = userID

        homeVC.coordinator = self
    }

    // MARK: - HISTORIAL DEL ABOGADO

    func goToAppointmentHistory() {

        guard SessionManager.shared.lawyerId == userID else {

            return
        }

        let historyVC =
            LawyerAppointmentHistoryCollectionViewController()

        historyVC.hidesBottomBarWhenPushed = true

        navigationController?.pushViewController(

            historyVC,

            animated: true
        )
    }
}
