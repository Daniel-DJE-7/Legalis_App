//
//  ClientCoordinator.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 7/9/26.
//

import UIKit

protocol ClientCoordinatorDelegate: AnyObject {

    func clientCoordinatorDidSignUpSuccessfully(
        _ coordinator: ClientCoordinator,
        userID: Int
    )

    func clientCoordinatorRequiresLogin(
        _ coordinator: ClientCoordinator
    )

}

class ClientCoordinator: Coordinator {

    var navigationController: UINavigationController?

    weak var viewController: UIViewController?

    weak var delegate: ClientCoordinatorDelegate?

    init(viewController: UIViewController?) {

        self.viewController = viewController

    }

    func start() {

        let vc = ClientsSignUpViewController()

        vc.coordinator = self

        vc.modalPresentationStyle = .fullScreen

        vc.modalTransitionStyle = .coverVertical

        viewController?.present(vc, animated: true)

    }

    // MARK: - REGISTRO Y AUTENTICACIÓN EXITOSOS

    func userDidSingUpSuccessfully(userID: Int) {

        delegate?.clientCoordinatorDidSignUpSuccessfully(
            self,
            userID: userID
        )

        viewController?.dismiss(animated: false)

    }

    // MARK: - REGISTRO EXITOSO SIN AUTENTICACIÓN

    func registrationRequiresLogin() {

        delegate?.clientCoordinatorRequiresLogin(self)

        viewController?.dismiss(animated: false)

    }

}
