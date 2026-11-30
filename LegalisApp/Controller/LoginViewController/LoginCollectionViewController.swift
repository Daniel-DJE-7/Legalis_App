import UIKit

@MainActor
protocol LoginCollectionViewControllerDelegate: AnyObject {

    func loginDidFinish(
        with profile: AuthenticatedProfileModel
    )
}

class LoginCollectionViewController: CoreCollectionViewController {

    weak var delegate: LoginCollectionViewControllerDelegate?

    private weak var loginCell: LoginCollectionViewCell?

    private var isLoggingIn = false

  override var preferredStatusBarStyle: UIStatusBarStyle {

      return .lightContent

  }
  
  // MARK: - CICLO DE VIDA
  override func viewDidLoad() {

      super.viewDidLoad()

      collectionView.backgroundColor = .systemGray6

      collectionView.isScrollEnabled = false

      collectionView.contentInsetAdjustmentBehavior = .never

      registerCells()

      configureLayout()

  }

  override func viewWillAppear(_ animated: Bool) {

      super.viewWillAppear(animated)

      navigationController?.setNavigationBarHidden(
          true,
          animated: animated
      )

  }

  override func viewWillDisappear(_ animated: Bool) {

      super.viewWillDisappear(animated)

      navigationController?.setNavigationBarHidden(
          false,
          animated: animated
      )

  }
  
    override func viewDidLayoutSubviews() {

        super.viewDidLayoutSubviews()

        collectionView.frame = view.bounds
    }

    // MARK: - REGISTER CELLS

    func registerCells() {

        collectionView.register(LoginCollectionViewCell.self, forCellWithReuseIdentifier: LoginCollectionViewCell.identifier)
    }

    // MARK: - LAYOUT OF COLLECTION VIEW

    func configureLayout() {

        let layout = UICollectionViewCompositionalLayout {
            sectionIndex, _ -> NSCollectionLayoutSection in

            return self.createSectionLayout(
                section: sectionIndex
            )
        }

        collectionView.setCollectionViewLayout(
            layout,
            animated: false
        )
    }

    func createSectionLayout(
        section: Int
    ) -> NSCollectionLayoutSection {

        let item = NSCollectionLayoutItem(

            layoutSize: NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1),
                heightDimension: .fractionalHeight(1)
            )
        )

        let group = NSCollectionLayoutGroup.horizontal(

            layoutSize: item.layoutSize,

            subitems: [item]
        )

        let section = NSCollectionLayoutSection(
            group: group
        )

        return section
    }

    // MARK: - ESTADO DE CARGA

    private func setLoading(_ isLoading: Bool) {

        isLoggingIn = isLoading

        loginCell?.loginBtn.isEnabled = !isLoading

        loginCell?.emailTxtField.isEnabled = !isLoading

        loginCell?.passwordTxtField.isEnabled = !isLoading

        loginCell?.changePasswordBtn.isEnabled = !isLoading
    }

  // MARK: - PROCESAR RESPUESTA DEL LOGIN
  private func handleLoginResponse(_ response: LoginResponseModel) {

      // Iniciar sesión y activar el perfil principal

      guard SessionManager.shared.startSession(
          with: response
      ) else {

          showLoginError(
              "No fue posible activar el perfil principal."
          )

          return

      }

      // Obtener el perfil activo

      guard let profile = SessionManager.shared.activeProfile else {

          SessionManager.shared.logout()

          showLoginError(
              "No se encontró un perfil activo."
          )

          return

      }

      // Limpiar el campo de contraseña

      loginCell?.passwordTxtField.text = nil

      // Finalizar el inicio de sesión

      finishLogin(with: profile)

  }

    // MARK: - LOGIN EXITOSO

    private func finishLogin(
        with profile: AuthenticatedProfileModel
    ) {

        print("Inicio de sesión exitoso")

        print("ID del usuario:", profile.user.id)

        print("Tipo de cuenta:", profile.user.accountType)

        delegate?.loginDidFinish(with: profile)
    }

    // MARK: - MOSTRAR ERRORES

    private func showLoginError(
        _ message: String
    ) {

        let alert = UIAlertController(

            title: "Inicio de sesión",

            message: message,

            preferredStyle: .alert
        )

        alert.addAction(

            UIAlertAction(
                title: "Aceptar",
                style: .default
            )
        )

        present(alert, animated: true)
    }
}

// MARK: - COLLECTION VIEW

extension LoginCollectionViewController:
    UICollectionViewDelegateFlowLayout {

    override func numberOfSections(
        in collectionView: UICollectionView
    ) -> Int {

        return 1
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        numberOfItemsInSection section: Int
    ) -> Int {

        return 1
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {

        guard let cell = collectionView.dequeueReusableCell(

            withReuseIdentifier:
                LoginCollectionViewCell.identifier,

            for: indexPath

        ) as? LoginCollectionViewCell else {

            return UICollectionViewCell()
        }

        cell.backgroundColor = .orange

        // Conectar el delegado de la celda

        cell.delegate = self

        loginCell = cell

        cell.loginBtn.isEnabled = !isLoggingIn

        cell.emailTxtField.isEnabled = !isLoggingIn

        cell.passwordTxtField.isEnabled = !isLoggingIn

        cell.changePasswordBtn.isEnabled = !isLoggingIn

        return cell
    }
}

// MARK: - LOGIN CELL DELEGATE

extension LoginCollectionViewController:
    LoginCollectionViewCellDelegate {

    func didTapLogin(
        email: String,
        password: String
    ) {

        guard !isLoggingIn else {
            return
        }

        // Validar correo electrónico

        guard !email.isEmpty else {

            showLoginError(
                "Ingresa tu correo electrónico."
            )

            return
        }

        // Validar contraseña

        guard !password.isEmpty else {

            showLoginError(
                "Ingresa tu contraseña."
            )

            return
        }

        // Ocultar teclado

        view.endEditing(true)

        // Crear modelo de credenciales

        let credentials = LoginRequestModel(

            email: email,

            password: password
        )

        setLoading(true)

        // Realizar petición a FastAPI

        Task { @MainActor [weak self] in

            guard let self = self else {
                return
            }

            do {

                let response = try await APICaller.shared.login(
                    credentials: credentials
                )

                self.setLoading(false)

                self.handleLoginResponse(response)

            } catch {

                self.setLoading(false)

                self.showLoginError(
                    error.localizedDescription
                )
            }
        }
    }
}
