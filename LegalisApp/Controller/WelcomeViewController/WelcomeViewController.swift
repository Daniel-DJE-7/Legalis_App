//
//  WelcomeViewController.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 29/4/26.
//
import UIKit

class WelcomeViewController: UIViewController,  welcomeViewDelegate,
                             ClientCoordinatorDelegate, LawyerCoordinatorDelegate {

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

        self.clientCoordinator = ClientCoordinator(
            viewController: self
        )

        self.clientCoordinator?.delegate = self

        self.clientCoordinator?.start()

    }

    // MARK: - REGISTRO ABOGADO

    func lawyerSignUp() {

        self.lawyerCoordinator = LawyerCoordinator(
            viewController: self
        )

        self.lawyerCoordinator?.delegate = self

        self.lawyerCoordinator?.start()

    }

    // MARK: - CLIENT COORDINATOR DELEGATE
    func clientCoordinatorDidSignUpSuccessfully(_ coordinator: ClientCoordinator, userID: Int) {

        // Registrar que existe una cuenta

        AppPreferences.markAccountAsRegistered()

        // Navegar al Home del cliente

        mainCoordinator?.switchToFlow(
            for: .client,
            userID: userID
        )

        // Liberar el coordinador

        self.clientCoordinator = nil

    }

    // MARK: - LAWYER COORDINATOR DELEGATE

    func lawyerCoordinatorDidSignUpSuccessfully(_ coordinator: LawyerCoordinator, userID: Int) {

        // Registrar que existe una cuenta

        AppPreferences.markAccountAsRegistered()

        // Navegar al Home del abogado

        mainCoordinator?.switchToFlow(
            for: .lawyer,
            userID: userID
        )

        // Liberar el coordinador

        self.lawyerCoordinator = nil

    }

}
