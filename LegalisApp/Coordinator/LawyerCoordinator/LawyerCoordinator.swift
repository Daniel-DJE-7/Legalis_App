//
//  LawyerCoordinator.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 7/9/26.
//

import UIKit

protocol LawyerCoordinatorDelegate: AnyObject {

    func lawyerCoordinatorDidSignUpSuccessfully(_ coordinator: LawyerCoordinator, userID: Int)

    func lawyerCoordinatorRequiresLogin(_ coordinator: LawyerCoordinator)

}

class LawyerCoordinator: Coordinator {

    var navigationController: UINavigationController?

    weak var viewController: UIViewController?

    weak var delegate: LawyerCoordinatorDelegate?

    init(viewController: UIViewController?) {

        self.viewController = viewController

    }

    func start() {

        let vc = LawyersSignUpViewController()

        vc.coordinator = self

        vc.modalTransitionStyle = .flipHorizontal

        vc.modalPresentationStyle = .fullScreen

        viewController?.present(vc, animated: true)

    }

    // MARK: - REGISTRO Y AUTENTICACIÓN EXITOSOS

    func userDidSignUpSuccessfully(userID: Int) {

        delegate?.lawyerCoordinatorDidSignUpSuccessfully(
            self,
            userID: userID
        )

        viewController?.dismiss(animated: false)

    }

    // MARK: - REGISTRO EXITOSO SIN AUTENTICACIÓN

    func registrationRequiresLogin() {

        delegate?.lawyerCoordinatorRequiresLogin(self)

        viewController?.dismiss(animated: false)

    }

}
