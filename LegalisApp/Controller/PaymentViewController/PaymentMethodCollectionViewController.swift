//
//  PaymentMethodCollectionViewController.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 1/7/26.
//

import UIKit

private enum SectionPayment: Int, CaseIterable {
    case header
    case paymentOption
    case paymentMethod
    case continueBtn
}

private enum PaymentOption {
    case card
    case cash
}

@MainActor
class PaymentMethodCollectionViewController: CoreCollectionViewController {

    // MARK: - PROPIEDADES

    private let titleMethodPayment = "MÉTODOS DE PAGO"

    private let methods: [PaymentMethod] = [
        .creditCard,
        .debitCard
    ]

    weak var coordinator: BookingCoordinator?

    var appointment: AppointmentDraftModel?
    private var selectedPaymentMethod: PaymentMethod?
  
    private var selectedPaymentOption: PaymentOption = .card

    private var showsCardMethods: Bool {
        isValidAppointment &&
        selectedPaymentOption == .card
    }

    private var showsCashButton: Bool {
        allowsCashPayment &&
        selectedPaymentOption == .cash
    }

    private var isCreatingCashPayment = false

  private var isValidAppointment: Bool {

      appointment?.isValid == true
  }

    private var allowsCashPayment: Bool {

        isValidAppointment &&
        appointment?.modality == "IN_PERSON"
    }

    // MARK: - VIEW DID LOAD

    override func viewDidLoad() {

        super.viewDidLoad()

        collectionView.backgroundColor = .systemGray6
        collectionView.allowsSelection = true

        setUpNavBar()
        registerCells()
        configureLayout()
    }

    override func viewDidAppear(_ animated: Bool) {

        super.viewDidAppear(animated)

        collectionView.reloadData()

        guard isValidAppointment else {

            showPaymentError(
                "No se encontró una cita válida para realizar el pago."
            )

            return
        }
    }

    override func viewDidLayoutSubviews() {

        super.viewDidLayoutSubviews()

        collectionView.frame = view.bounds
    }

    // MARK: - NAVIGATION BAR

    private func setUpNavBar() {

        navigationItem.title = "Legalis"

        navigationController?.navigationBar.titleTextAttributes = [

            .font: UIFont(
                name: "Inter-Regular_SemiBold",
                size: 17
            ) ?? UIFont.systemFont(
                ofSize: 17,
                weight: .semibold
            ),

            .kern: -0.43,

            .foregroundColor: UIColor(
                red: 0,
                green: 0.0526,
                blue: 0.1398,
                alpha: 1
            )
        ]

        navigationController?.navigationBar.prefersLargeTitles = false

        navigationItem.largeTitleDisplayMode = .never

        let backBtn = UIBarButtonItem(
            image: UIImage(systemName: "arrow.backward"),
            style: .plain,
            target: self,
            action: #selector(backBtnTapped)
        )

        backBtn.tintColor = UIColor(
            red: 0,
            green: 0.1063,
            blue: 0.2393,
            alpha: 1
        )

        navigationItem.leftBarButtonItem = backBtn

        let closeBtn = UIBarButtonItem(
            image: UIImage(named: "closeSymbol") ??
                UIImage(systemName: "xmark"),
            style: .plain,
            target: self,
            action: #selector(closeBtnTapped)
        )

        closeBtn.tintColor = backBtn.tintColor

        navigationItem.rightBarButtonItem = closeBtn
    }

    @objc private func backBtnTapped() {

        guard !isCreatingCashPayment else {
            return
        }

        navigationController?.popViewController(
            animated: true
        )
    }

  @objc private func closeBtnTapped() {

      guard !isCreatingCashPayment else {
          return
      }

      coordinator?.closePaymentSheet()
  }

    // MARK: - REGISTRAR CELDAS

  private func registerCells() {

      collectionView.register(
          PaymentHeaderMethodCollectionViewCell.self,
          forCellWithReuseIdentifier:
              PaymentHeaderMethodCollectionViewCell.identifier
      )

      collectionView.register(
          PaymentOptionCollectionViewCell.self,
          forCellWithReuseIdentifier:
              PaymentOptionCollectionViewCell.identifier
      )

      collectionView.register(
          MethodCollectionViewCell.self,
          forCellWithReuseIdentifier:
              MethodCollectionViewCell.identifier
      )

      collectionView.register(
          PaymentButtonsCollectionViewCell.self,
          forCellWithReuseIdentifier:
              PaymentButtonsCollectionViewCell.identifier
      )

      collectionView.register(
          HeaderSecondSectionCollectionViewCell.self,
          forSupplementaryViewOfKind:
              UICollectionView.elementKindSectionHeader,
          withReuseIdentifier:
              HeaderSecondSectionCollectionViewCell.identifier
      )
  }

    // MARK: - COMPOSITIONAL LAYOUT

    private func configureLayout() {

        let layout = UICollectionViewCompositionalLayout {
            [weak self] sectionIndex, _ in

            self?.createSectionLayout(
                section: sectionIndex
            )
        }

        collectionView.setCollectionViewLayout(
            layout,
            animated: false
        )
    }

  private func createSectionLayout(
      section: Int
  ) -> NSCollectionLayoutSection {

      let sectionType = SectionPayment(
          rawValue: section
      ) ?? .header

      let height: NSCollectionLayoutDimension

      switch sectionType {

      case .header:
          height = .estimated(200)

      case .paymentOption:
          height = .absolute(80)

      case .paymentMethod:
          height = .absolute(44)

      case .continueBtn:
          height = .estimated(
              showsCashButton ? 68 : 95
          )
      }

      let size = NSCollectionLayoutSize(
          widthDimension: .fractionalWidth(1),
          heightDimension: height
      )

      let item = NSCollectionLayoutItem(
          layoutSize: size
      )

      let group = NSCollectionLayoutGroup.vertical(
          layoutSize: size,
          subitems: [item]
      )

      let layoutSection = NSCollectionLayoutSection(
          group: group
      )

      switch sectionType {

      case .header:
          break

      case .paymentOption:

          if allowsCashPayment {

              layoutSection.contentInsets =
                  NSDirectionalEdgeInsets(
                      top: 8,
                      leading: 16,
                      bottom: 12,
                      trailing: 16
                  )
          }

      case .paymentMethod:

          if showsCardMethods {

              let header =
                  NSCollectionLayoutBoundarySupplementaryItem(
                      layoutSize: NSCollectionLayoutSize(
                          widthDimension: .fractionalWidth(1),
                          heightDimension: .absolute(20)
                      ),
                      elementKind:
                          UICollectionView.elementKindSectionHeader,
                      alignment: .topLeading
                  )

              layoutSection.boundarySupplementaryItems = [
                  header
              ]
          }

      case .continueBtn:

          layoutSection.contentInsets =
              NSDirectionalEdgeInsets(
                  top: 16,
                  leading: 16,
                  bottom: 16,
                  trailing: 16
              )
      }

      return layoutSection
  }

    // MARK: - ACTUALIZAR BOTONES

  private func updatePaymentButtons() {

      let indexPath = IndexPath(
          item: 0,
          section: SectionPayment.continueBtn.rawValue
      )

      guard let cell = collectionView.cellForItem(
          at: indexPath
      ) as? PaymentButtonsCollectionViewCell else {
          return
      }

      cell.configure(
          allowsCashPayment: showsCashButton,
          showsCardPayment: showsCardMethods,
          hasSelectedCard:
              selectedPaymentMethod != nil &&
              isValidAppointment,
          isProcessingPayment: isCreatingCashPayment
      )
  }
  
  private func selectPaymentOption(
      _ option: PaymentOption
  ) {

      guard !isCreatingCashPayment,
            isValidAppointment else {
          return
      }

      if option == .cash && !allowsCashPayment {
          return
      }

      guard selectedPaymentOption != option else {
          return
      }

      selectedPaymentOption = option

      // Limpiar la tarjeta seleccionada anteriormente.
      selectedPaymentMethod = nil

      // Reconstruir el layout para eliminar los espacios
      // y encabezados de las secciones ocultas.
      configureLayout()

      collectionView.reloadData()
  }

    // MARK: - MOSTRAR ERROR

    private func showPaymentError(
        _ message: String
    ) {

        guard viewIfLoaded?.window != nil,
              presentedViewController == nil else {

            return
        }

        let alert = UIAlertController(
            title: "Métodos de pago",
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

// MARK: - COLLECTION VIEW DATA SOURCE

extension PaymentMethodCollectionViewController:
    UICollectionViewDelegateFlowLayout {

    override func numberOfSections(
        in collectionView: UICollectionView
    ) -> Int {

        SectionPayment.allCases.count
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        numberOfItemsInSection section: Int
    ) -> Int {

        guard let section = SectionPayment(
            rawValue: section
        ) else {
            return 0
        }

        switch section {

        case .header:
            return appointment == nil ? 0 : 1

        case .paymentOption:
            return allowsCashPayment ? 1 : 0

        case .paymentMethod:
            return showsCardMethods ? methods.count : 0

        case .continueBtn:
            return isValidAppointment ? 1 : 0
        }
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {

        guard let section = SectionPayment(
            rawValue: indexPath.section
        ) else {
            return UICollectionViewCell()
        }

        switch section {

        case .header:

            guard let cell =
                collectionView.dequeueReusableCell(
                    withReuseIdentifier:
                        PaymentHeaderMethodCollectionViewCell.identifier,
                    for: indexPath
                ) as? PaymentHeaderMethodCollectionViewCell else {

                return UICollectionViewCell()
            }

            if let appointment = appointment {
                cell.configure(with: appointment)
            }

            return cell

        case .paymentOption:

            guard let cell =
                collectionView.dequeueReusableCell(
                    withReuseIdentifier:
                        PaymentOptionCollectionViewCell.identifier,
                    for: indexPath
                ) as? PaymentOptionCollectionViewCell else {

                return UICollectionViewCell()
            }

            cell.configure(
                isCashSelected:
                    selectedPaymentOption == .cash
            )

            cell.onOptionSelected = {
                [weak self] isCash in

                self?.selectPaymentOption(
                    isCash ? .cash : .card
                )
            }

            return cell

        case .paymentMethod:

            guard let cell =
                collectionView.dequeueReusableCell(
                    withReuseIdentifier:
                        MethodCollectionViewCell.identifier,
                    for: indexPath
                ) as? MethodCollectionViewCell else {

                return UICollectionViewCell()
            }

            let method = methods[indexPath.item]

            cell.configure(
                with: method,
                isSelected:
                    selectedPaymentMethod == method
            )

            return cell

        case .continueBtn:

            guard let cell =
                collectionView.dequeueReusableCell(
                    withReuseIdentifier:
                        PaymentButtonsCollectionViewCell.identifier,
                    for: indexPath
                ) as? PaymentButtonsCollectionViewCell else {

                return UICollectionViewCell()
            }

            cell.delegate = self

            cell.configure(
                allowsCashPayment: showsCashButton,
                showsCardPayment: showsCardMethods,
                hasSelectedCard:
                    selectedPaymentMethod != nil &&
                    isValidAppointment,
                isProcessingPayment:
                    isCreatingCashPayment
            )

            return cell
        }
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        viewForSupplementaryElementOfKind kind: String,
        at indexPath: IndexPath
    ) -> UICollectionReusableView {

        guard kind ==
                UICollectionView.elementKindSectionHeader,

              let header =
                collectionView.dequeueReusableSupplementaryView(
                    ofKind: kind,
                    withReuseIdentifier:
                        HeaderSecondSectionCollectionViewCell.identifier,
                    for: indexPath
                ) as? HeaderSecondSectionCollectionViewCell else {

            return UICollectionReusableView()
        }

        header.configure(
            with: "TIPO DE TARJETA"
        )

        return header
    }

    // MARK: - SELECCIONAR CRÉDITO O DÉBITO

    override func collectionView(
        _ collectionView: UICollectionView,
        didSelectItemAt indexPath: IndexPath
    ) {

        collectionView.deselectItem(
            at: indexPath,
            animated: false
        )

        guard indexPath.section ==
                SectionPayment.paymentMethod.rawValue,

              !isCreatingCashPayment,

              showsCardMethods,

              methods.indices.contains(
                indexPath.item
              ) else {

            return
        }

        selectedPaymentMethod =
            methods[indexPath.item]

        collectionView.reloadSections(
            IndexSet(
                integer:
                    SectionPayment.paymentMethod.rawValue
            )
        )

        updatePaymentButtons()
    }
}

// MARK: - ACCIONES DE PAGO

extension PaymentMethodCollectionViewController:
    PaymentButtonsCollectionViewCellDelegate {

    // MARK: - PAGO CON TARJETA

  func onVirtualPaymentPressed() {

      guard !isCreatingCashPayment,
            isValidAppointment,
            selectedPaymentOption == .card else {

          showPaymentError(
              "La cita no está disponible para realizar el pago con tarjeta."
          )

          return
      }

      guard let selectedMethod = selectedPaymentMethod,

            selectedMethod == .creditCard ||
            selectedMethod == .debitCard else {

          showPaymentError(
              "Selecciona una tarjeta de crédito o débito."
          )

          return
      }

      coordinator?.goToFillCardInformationPaymentMethod(
          paymentMethod: selectedMethod
      )
  }

    // MARK: - PAGO EN EFECTIVO

  func onPhysicalPaymentPressed() {

      guard !isCreatingCashPayment,
            showsCashButton else {

          return
      }

      registerCashPayment()
  }

  // MARK: - CONTRATAR CITA Y REGISTRAR PAGO EN EFECTIVO

  private func registerCashPayment() {

      guard !isCreatingCashPayment else {
          return
      }

      guard let clientId = SessionManager.shared.clientId else {

          showPaymentError(
              "Debes iniciar sesión con un perfil cliente."
          )

          return
      }

      guard let coordinator = coordinator,

            let appointment = appointment,

            appointment.idClient == clientId,

            appointment.isValid,

            allowsCashPayment,

            showsCashButton else {

          showPaymentError(
              "La contratación no permite registrar un pago presencial."
          )

          return
      }

      let sessionIdentifier = appointment.sessionIdentifier

      // Bloquear la interfaz mientras se registra
      // la cita junto con su pago.

      isCreatingCashPayment = true

      view.isUserInteractionEnabled = false

      navigationController?
          .navigationBar.isUserInteractionEnabled = false

      navigationController?
          .interactivePopGestureRecognizer?.isEnabled = false

      navigationController?.isModalInPresentation = true

      updatePaymentButtons()

      // Construir la solicitud definitiva.

      let request = AppointmentCreateModel(

          startTime: appointment.startTime,

          durationHours: appointment.durationHours,

          modality: appointment.modality,

          idLawyer: appointment.idLawyer,

          paymentMethod: PaymentMethod.cash.rawValue,

          expectedPrice: appointment.price
      )

      Task { @MainActor [weak self] in

          guard let self = self else {
              return
          }

          do {

              // FastAPI registra la cita y el pago
              // dentro de una misma transacción.

              let response = try await APICaller.shared
                  .createAppointment(
                      appointment: request
                  )

              // Comprobar que la sesión sigue vigente.

              guard SessionManager.shared.sessionIdentifier ==
                      sessionIdentifier,

                    SessionManager.shared.clientId ==
                      clientId else {

                  self.finishCashPayment()

                  return
              }

              // Validar el pago incluido en la respuesta.

              guard response.payments.count == 1,

                    let payment = response.payments.first,

                    payment.idPayment > 0,

                    payment.appointmentId ==
                      response.idAppointment,

                    payment.paymentMethod ==
                      PaymentMethod.cash.rawValue,

                    payment.paymentStatus ==
                      PaymentStatus.pendingInPerson.rawValue,

                    let pendingAmount = Int(
                      exactly: payment.amount
                    ),

                    pendingAmount > 0,

                    pendingAmount == appointment.price else {

                  throw APIError.invalidResponse
              }

              // Validar y conservar la cita real
              // dentro del coordinador.

              guard coordinator.didCreateAppointment(
                  response
              ) else {

                  throw APIError.invalidResponse
              }

              self.finishCashPayment()

              guard self.viewIfLoaded?.window != nil else {
                  return
              }

              print("Cita registrada:", response.idAppointment)

              print("Pago registrado:", payment.idPayment)

              print("Cliente:", response.idClient)

              print("Abogado:", response.idLawyer)

              print("Valor pendiente:", pendingAmount)

              print("Estado cita:", response.appointmentStatus)

              print("Estado pago:", payment.paymentStatus)

              // Mostrar el resultado de la contratación.

              coordinator.goToPendingCashPayment(

                  appointmentId: response.idAppointment,

                  pendingAmount: pendingAmount
              )

          } catch {

              self.finishCashPayment()

              guard SessionManager.shared.sessionIdentifier ==
                      sessionIdentifier,

                    SessionManager.shared.clientId ==
                      clientId,

                    self.viewIfLoaded?.window != nil else {

                  return
              }

              // No asumir que la cita no existe.
              // El servidor pudo registrarla antes de
              // perderse la conexión con el dispositivo.

              let alert = UIAlertController(

                  title: "Verificar contratación",

                  message: """
                  \(error.localizedDescription)

                  Consulta Mis citas antes de intentar contratar nuevamente.
                  """,

                  preferredStyle: .alert
              )

              alert.addAction(

                  UIAlertAction(

                      title: "Aceptar",

                      style: .default

                  ) { [weak self] _ in

                      self?.coordinator?.closePaymentSheet()
                  }
              )

              self.present(alert, animated: true)
          }
      }
  }

    // MARK: - RESTABLECER INTERFAZ

    private func finishCashPayment() {

        isCreatingCashPayment = false

        view.isUserInteractionEnabled = true

        navigationController?
            .navigationBar.isUserInteractionEnabled = true

        navigationController?
            .interactivePopGestureRecognizer?.isEnabled = true

        navigationController?.isModalInPresentation = false

        updatePaymentButtons()
    }
}
