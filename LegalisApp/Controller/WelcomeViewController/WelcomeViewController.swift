//
//  WelcomeViewController.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 29/4/26.
//
import UIKit

class WelcomeViewController: UIViewController,
                             welcomeViewDelegate,
                             ClientCoordinatorDelegate,
                             LawyerCoordinatorDelegate {

    var mainCoordinator: AppCoordinator?

    var clientCoordinator: ClientCoordinator?

    var lawyerCoordinator: LawyerCoordinator?

    // MARK: - LOAD VIEW

    override func loadView() {

        let welcomeView = WelcomeView()

        welcomeView.delegate = self

        view = welcomeView

    }

    override func viewDidLoad() {

        super.viewDidLoad()

    }

    // MARK: - REGISTRO CLIENTE

    func clientSignUp() {

        clientCoordinator = ClientCoordinator(
            viewController: self
        )

        clientCoordinator?.delegate = self

        clientCoordinator?.start()

    }

    // MARK: - REGISTRO ABOGADO

    func lawyerSignUp() {

        lawyerCoordinator = LawyerCoordinator(
            viewController: self
        )

        lawyerCoordinator?.delegate = self

        lawyerCoordinator?.start()

    }

    // MARK: - CLIENTE REGISTRADO Y AUTENTICADO

    func clientCoordinatorDidSignUpSuccessfully(_ coordinator: ClientCoordinator, userID: Int) {

        mainCoordinator?.switchToFlow(
            for: .client,
            userID: userID
        )

        clientCoordinator = nil

    }

    // MARK: - ABOGADO REGISTRADO Y AUTENTICADO

    func lawyerCoordinatorDidSignUpSuccessfully(_ coordinator: LawyerCoordinator, userID: Int) {

        mainCoordinator?.switchToFlow(
            for: .lawyer,
            userID: userID
        )

        lawyerCoordinator = nil

    }

    // MARK: - CLIENTE REGISTRADO SIN AUTENTICACIÓN
    func clientCoordinatorRequiresLogin(_ coordinator: ClientCoordinator) {

        mainCoordinator?.logout()

        clientCoordinator = nil

    }

    // MARK: - ABOGADO REGISTRADO SIN AUTENTICACIÓN

    func lawyerCoordinatorRequiresLogin(_ coordinator: LawyerCoordinator) {

        mainCoordinator?.logout()

        lawyerCoordinator = nil

    }

}
