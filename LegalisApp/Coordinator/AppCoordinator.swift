//
//  AppCoordinator.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 8/7/26.
//

import UIKit

@MainActor
class AppCoordinator: Coordinator {

    var childCoordinators: [Coordinator] = []

    var navigationController: UINavigationController?

    private var isCreatingProfile = false

  init(navigationController: UINavigationController?) {
      self.navigationController = navigationController

      NotificationCenter.default.addObserver(
          self,
          selector: #selector(handleSessionExpired),
          name: .legalisSessionExpired,
          object: nil
      )
  }

  deinit {

      NotificationCenter.default.removeObserver(self)
  }

    // MARK: - NAVEGACIÓN INICIAL

    func start() {

        if AppPreferences.hasRegisteredAccount {

            let loginVC = LoginCollectionViewController()

            loginVC.delegate = self

            navigationController?.setViewControllers(
                [loginVC],
                animated: false
            )

        } else {

            let welcomeVC = WelcomeViewController()

            welcomeVC.mainCoordinator = self

            navigationController?.setViewControllers(
                [welcomeVC],
                animated: false
            )
        }
    }

    // MARK: - INICIAR SESIÓN

    func goToLogin() {

        let loginVC = LoginCollectionViewController()

        loginVC.delegate = self

        navigationController?.pushViewController(
            loginVC,
            animated: true
        )
    }

    // MARK: - NAVEGACIÓN SEGÚN EL PERFIL

    func switchToFlow(
        for userType: UserType,
        userID: Int? = nil
    ) {

        guard let userID = userID else {

            print("Error: no se recibió el ID del usuario.")

            return
        }

        guard let window = getMainWindow() else {

            print("Error: no se encontró la ventana principal.")

            return
        }

        childCoordinators.removeAll()

        let configureTabBar: MainTabBarItemNavigationController?

        switch userType {

        case .client:

            let clientTabBarCoordinator =
                MainClientTabBarCoordinator(
                    navigationController: navigationController
                        ?? UINavigationController(),
                    userID: userID
                )

            clientTabBarCoordinator.parentCoordinator = self

            childCoordinators.append(
                clientTabBarCoordinator
            )

            clientTabBarCoordinator.start()

            configureTabBar =
                clientTabBarCoordinator.tabBarController

        case .lawyer:

            let lawyerTabBarCoordinator =
                MainLawyerTabBarCoordinator(
                    navigationController: navigationController
                        ?? UINavigationController(),
                    userID: userID
                )

            lawyerTabBarCoordinator.parentCoordinator = self

            childCoordinators.append(
                lawyerTabBarCoordinator
            )

            lawyerTabBarCoordinator.start()

            configureTabBar =
                lawyerTabBarCoordinator.tabBarController
        }

        guard let tabBarToPresent = configureTabBar else {

            return
        }

        window.rootViewController = tabBarToPresent

        UIView.transition(
            with: window,
            duration: 0.3,
            options: .transitionCrossDissolve,
            animations: nil
        )
    }

    // MARK: - NAVEGAR AL PERFIL AUTENTICADO

    private func navigateToAuthenticatedProfile(
        _ profile: AuthenticatedProfileModel
    ) {

        switch profile.user.accountType {

        case "client":

            switchToFlow(
                for: .client,
                userID: profile.user.id
            )

        case "lawyer":

            switchToFlow(
                for: .lawyer,
                userID: profile.user.id
            )

        default:

            logout()

            print("Error: tipo de cuenta desconocido.")
        }
    }

    // MARK: - CAMBIAR PERFIL AUTENTICADO

    @discardableResult
    func switchProfile(userId: Int) -> Bool {

        guard SessionManager.shared.isAuthenticated,
              getMainWindow() != nil else {

            return false
        }

        // Evitar reconstruir el flujo del perfil actual

        if SessionManager.shared.currentUser?.id == userId {

            return true
        }

        // Activar el perfil seleccionado

        guard SessionManager.shared.selectProfile(
            userId: userId
        ) else {

            return false
        }

        guard let profile = SessionManager.shared.activeProfile else {

            return false
        }

        // Navegar al Home del perfil seleccionado

        navigateToAuthenticatedProfile(profile)

        return true
    }

    // MARK: - CONFIRMAR CREACIÓN DEL SEGUNDO PERFIL

    func confirmSecondaryProfileCreation(
        accountType: String,
        from viewController: UIViewController
    ) {

        guard !isCreatingProfile,
              SessionManager.shared.availableProfileType == accountType else {

            return
        }

        let profileName = accountType == "lawyer"
            ? "abogado"
            : "cliente"

        let alert = UIAlertController(
            title: "Crear perfil \(profileName)",
            message: """
            ¿Deseas crear un perfil de \(profileName) utilizando \
            los datos de tu cuenta actual?
            """,
            preferredStyle: .alert
        )

        let cancelAction = UIAlertAction(
            title: "Cancelar",
            style: .cancel
        )

        let createAction = UIAlertAction(
            title: "Crear perfil",
            style: .default
        ) { [weak self, weak viewController] _ in

            guard let viewController = viewController else {

                return
            }

            self?.createSecondaryProfile(
                accountType: accountType,
                from: viewController
            )
        }

        alert.addAction(cancelAction)

        alert.addAction(createAction)

        viewController.present(
            alert,
            animated: true
        )
    }

    // MARK: - CREAR SEGUNDO PERFIL

    private func createSecondaryProfile(
        accountType: String,
        from viewController: UIViewController
    ) {

        let session = SessionManager.shared

        guard !isCreatingProfile,
              session.isAuthenticated,
              session.availableProfileType == accountType,
              let accessToken = session.accessToken else {

            return
        }

        let sessionIdentifier = session.sessionIdentifier

        // Evitar solicitudes simultáneas

        isCreatingProfile = true

        // Deshabilitar temporalmente la interacción

        viewController.view.isUserInteractionEnabled = false

        viewController.navigationController?
            .navigationBar.isUserInteractionEnabled = false

        viewController.tabBarController?
            .tabBar.isUserInteractionEnabled = false

        Task { @MainActor [weak self, weak viewController] in

            guard let self = self else {

                return
            }

            do {

                // Solicitar la creación del perfil

                let profile = try await APICaller.shared
                    .createSecondaryProfile(
                        accountType: accountType,
                        accessToken: accessToken
                    )

                // Restablecer la interacción

                self.finishProfileCreation(
                    from: viewController
                )

                // Comprobar que la sesión no haya cambiado

                guard SessionManager.shared.sessionIdentifier ==
                        sessionIdentifier else {

                    return
                }

                // Agregar el nuevo perfil a la sesión

                guard profile.user.accountType == accountType,
                      SessionManager.shared.addProfile(profile) else {

                    throw APIError.invalidResponse
                }

                // Navegar al nuevo perfil

                guard self.switchProfile(
                    userId: profile.user.id
                ) else {

                    throw APIError.invalidResponse
                }

                print("Segundo perfil creado correctamente")

                print("ID del nuevo perfil: \(profile.user.id)")

                print("Tipo de perfil: \(profile.user.accountType)")

            } catch {

                self.finishProfileCreation(
                    from: viewController
                )

                // No modificar una sesión diferente

                guard SessionManager.shared.sessionIdentifier ==
                        sessionIdentifier else {

                    return
                }

                guard let viewController = viewController,
                      viewController.viewIfLoaded?.window != nil else {

                    return
                }

                self.showProfileCreationError(
                    error,
                    from: viewController
                )
            }
        }
    }

    // MARK: - FINALIZAR CREACIÓN DEL PERFIL

    private func finishProfileCreation(
        from viewController: UIViewController?
    ) {

        isCreatingProfile = false

        viewController?.view.isUserInteractionEnabled = true

        viewController?.navigationController?
            .navigationBar.isUserInteractionEnabled = true

        viewController?.tabBarController?
            .tabBar.isUserInteractionEnabled = true
    }

    // MARK: - ERROR AL CREAR PERFIL

    private func showProfileCreationError(
        _ error: Error,
        from viewController: UIViewController
    ) {

        let nsError = error as NSError

        var statusCode: Int?

        if let apiError = error as? APIError {

            if case .serverError(let code) = apiError {

                statusCode = code
            }

        } else if nsError.domain == "LegalisApp.Profiles" {

            statusCode = nsError.code
        }

        let title: String

        let message: String

        let requiresLogin: Bool

        switch statusCode {

        case 401:

            title = "Sesión expirada"

            message = "Debes iniciar sesión nuevamente."

            requiresLogin = true

        case 409:

            title = "Conflicto al crear perfil"

            message = """
            Existe un conflicto al crear el perfil. \
            Inicia sesión nuevamente para actualizar tus perfiles.
            """

            requiresLogin = true

        default:

            title = "Error al crear el perfil"

            message = """
            \(error.localizedDescription)

            Si el perfil fue creado pero no se recibió la respuesta, \
            vuelve a iniciar sesión para actualizar tus perfiles.
            """

            requiresLogin = false
        }

        let alert = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )

        if requiresLogin {

            let loginAction = UIAlertAction(
                title: "Iniciar sesión",
                style: .default
            ) { [weak self] _ in

                self?.logout()
            }

            alert.addAction(loginAction)

        } else {

            let acceptAction = UIAlertAction(
                title: "Entendido",
                style: .default
            )

            alert.addAction(acceptAction)
        }

        viewController.present(
            alert,
            animated: true
        )
    }
  
  // MARK: - GESTIONAR SESIÓN EXPIRADA

  @objc private func handleSessionExpired() {

      // No cerrar una nueva sesión iniciada posteriormente.

      guard !SessionManager.shared.isAuthenticated else {

          return
      }

      // Volver a la pantalla de inicio de sesión.

      logout()

      guard let window = getMainWindow(),
            let rootController = window.rootViewController else {

          return
      }

      let alert = UIAlertController(
          title: "Sesión expirada",
          message: """
          Por seguridad, debes iniciar sesión nuevamente \
          para continuar utilizando Legalis.
          """,
          preferredStyle: .alert
      )

      alert.addAction(
          UIAlertAction(
              title: "Entendido",
              style: .default
          )
      )

      rootController.present(
          alert,
          animated: true
      )
  }

    // MARK: - CERRAR SESIÓN

    func logout() {

      isCreatingProfile = false
        // Eliminar los perfiles y tokens de la memoria

        SessionManager.shared.logout()

        guard let window = getMainWindow() else {

            print("Error: no se encontró la ventana principal.")

            return
        }

        // Liberar los coordinadores del flujo anterior

        childCoordinators.removeAll()

        // Crear una nueva pantalla de login

        let loginVC = LoginCollectionViewController()

        loginVC.delegate = self

        // Crear una nueva navegación

        let newNavigationController = UINavigationController(
            rootViewController: loginVC
        )

        navigationController = newNavigationController

        // Establecer el login como nueva raíz

        window.rootViewController = newNavigationController

        UIView.transition(
            with: window,
            duration: 0.3,
            options: .transitionCrossDissolve,
            animations: nil
        )
    }

    // MARK: - OBTENER VENTANA PRINCIPAL

    private func getMainWindow() -> UIWindow? {

        if let window = navigationController?.viewIfLoaded?.window {

            return window
        }

        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
    }
}

// MARK: - LOGIN DELEGATE

extension AppCoordinator: LoginCollectionViewControllerDelegate {

    func loginDidFinish(
        with profile: AuthenticatedProfileModel
    ) {

        AppPreferences.markAccountAsRegistered()

        navigateToAuthenticatedProfile(profile)
    }
}
