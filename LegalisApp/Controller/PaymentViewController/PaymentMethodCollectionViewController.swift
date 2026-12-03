//
//  PaymentMethodCollectionViewController.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 1/7/26.
//

import UIKit

private enum SectionPayment: Int, CaseIterable {
  case header
  case paymentMethod
  case continueBtn
}

@MainActor
class PaymentMethodCollectionViewController: CoreCollectionViewController {

  private let titleMethodPayment = "MÉTODOS DE PAGO"
  private let methods = ["Crédito", "Débito"]
  
  weak var coordinator: BookingCoordinator?
  
  var appointmentId: Int = 0
  private var isCreatingCashPayment = false
  
    override func viewDidLoad() {
        super.viewDidLoad()
      collectionView.backgroundColor = .systemGray6
      
      setUpNavBar()
      registerCells()
      configureLayout()
    }
  
  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    
    collectionView.frame = view.bounds
  }

  //MARK: - SET UP NAVIGATION BAR
  private func setUpNavBar() {
   
    //title
    navigationItem.title = "Legalis"
    navigationController?.navigationBar.titleTextAttributes = [
      .font : UIFont(name: "Inter-Regular_SemiBold", size: 17) ?? UIFont(),
      .kern : -0.43,
      .foregroundColor : #colorLiteral(red: 0.002019579057, green: 0.05263461918, blue: 0.139893055, alpha: 1),
    ]
    
    navigationController?.navigationBar.prefersLargeTitles = false
    navigationController?.navigationBar.topItem?.backButtonTitle = nil
    
    //Back Btn
    let backBtnIcon = UIImage(systemName: "arrow.backward")
    
    let backBtn = UIBarButtonItem(image: backBtnIcon,
                                  style: .plain,
                                  target: self,
                                  action: #selector(backBtnTapped))
   
    backBtn.tintColor = UIColor(
      red: 0,
      green: 0.1063321754,
      blue: 0.2393084168,
      alpha: 1)
   
    navigationItem.leftBarButtonItem = backBtn
    
    //lock img
    let closeRightButton =  UIImage(named: "closeSymbol")
    
    let closeBtn = UIBarButtonItem(image: closeRightButton,
                                   style: .plain,
                                   target: self,
                                   action: #selector(closeBtnTapped))
   
    closeBtn.tintColor = UIColor(
      red: 0,
      green: 0.1063321754,
      blue: 0.2393084168,
      alpha: 1)
    
    navigationItem.rightBarButtonItem = closeBtn
  
  }
  
  @objc func backBtnTapped() {
    navigationController?.popViewController(animated: true)
  }
  
  @objc func closeBtnTapped() {
    dismiss(animated: true)
  }
  
  
  //MARK: - REGISTER CELLS
  func registerCells() {
    collectionView.register(PaymentHeaderMethodCollectionViewCell.self, forCellWithReuseIdentifier: PaymentHeaderMethodCollectionViewCell.identifier)
   
    collectionView.register(MethodCollectionViewCell.self, forCellWithReuseIdentifier: MethodCollectionViewCell.identifier)
    
    collectionView.register(PaymentButtonsCollectionViewCell.self, forCellWithReuseIdentifier: PaymentButtonsCollectionViewCell.identifier)
    
    collectionView.register(HeaderSecondSectionCollectionViewCell.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: HeaderSecondSectionCollectionViewCell.identifier)
  }
  
  //MARK: - LAYOUT OF COLLECTION VIEW
  func configureLayout() {
    let layout = UICollectionViewCompositionalLayout { sectionIndex, _ -> NSCollectionLayoutSection in
      return self.createSectionLayout(section: sectionIndex)
    }
    collectionView.setCollectionViewLayout(layout, animated: false)
  }
  
  func createSectionLayout(section: Int) -> NSCollectionLayoutSection {
    
    let header = [
      NSCollectionLayoutBoundarySupplementaryItem(
        layoutSize: NSCollectionLayoutSize(
          widthDimension: .fractionalWidth(1),
          heightDimension: .absolute(20)
        ),
        elementKind: UICollectionView.elementKindSectionHeader,
        alignment: .topLeading
      )
    ]

    switch section {
        
      //MARK: - Header section
      case 0:
        //firstItem
          let firstItem = NSCollectionLayoutItem(
            layoutSize: NSCollectionLayoutSize(
              widthDimension: .fractionalWidth(1),
              heightDimension: .estimated(200)
            )
          )
        //firstGroup
          let firstGroup = NSCollectionLayoutGroup.horizontal(
            layoutSize: firstItem.layoutSize,
            subitems: [firstItem]
          )
          
        //firstSection
          let firstSection = NSCollectionLayoutSection(group: firstGroup)
          return firstSection
    
      //MARK: - Payment method section
      case 1:
        //second Item
        let secondItem = NSCollectionLayoutItem(
          layoutSize: NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1),
            heightDimension: .absolute(40)
          )
        )
        //second group
        let secondGroup = NSCollectionLayoutGroup.vertical(
          layoutSize: secondItem.layoutSize,
          subitems: [secondItem]
        )
        
        //second section
        let secondSection = NSCollectionLayoutSection(group: secondGroup)
            secondSection.boundarySupplementaryItems = header
        return secondSection
     
      //MARK: - Button section
      case 2:
        //second Item
        let thirdItem = NSCollectionLayoutItem(
          layoutSize: NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1),
            heightDimension: .absolute(180)
          )
        )
        //second group
        let thirdGroup = NSCollectionLayoutGroup.vertical(
          layoutSize: thirdItem.layoutSize,
          subitems: [thirdItem]
        )
  
        //second section
        let thirdSection = NSCollectionLayoutSection(group: thirdGroup)
            thirdSection.contentInsets = NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 0, trailing: 16)
        return thirdSection
      
    //MARK: - Default section
    default:
      
        //item
        let defautltItem = NSCollectionLayoutItem(
          layoutSize: NSCollectionLayoutSize(
            widthDimension: .estimated(140),
            heightDimension: .absolute(200)
          )
        )
        //group
        let defaultGroup = NSCollectionLayoutGroup.vertical(
          layoutSize: defautltItem.layoutSize,
          subitem: defautltItem,
          count: 23
        )
        //section
        let defaultSection = NSCollectionLayoutSection(group: defaultGroup)
            
        return defaultSection
      
    }//end switch
  }
  
}

extension PaymentMethodCollectionViewController: UICollectionViewDelegateFlowLayout {
  
  override func numberOfSections(in collectionView: UICollectionView) -> Int {
    return SectionPayment.allCases.count
  }
  
  override func collectionView(_ collectionView: UICollectionView,
                               numberOfItemsInSection section: Int) -> Int {
    guard let section = SectionPayment(rawValue: section) else { return 0 }
   
    switch section {
    case .header:
     return 1
    case .paymentMethod:
     return 2
    case .continueBtn:
     return 1
    }
  }
  
  override func collectionView(_ collectionView: UICollectionView,
                               cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
    guard let section = SectionPayment(rawValue: indexPath.section) else {
      return UICollectionViewCell()
    }
    
    switch section {
    
    case .header:
      guard let cell = collectionView.dequeueReusableCell(
        withReuseIdentifier: PaymentHeaderMethodCollectionViewCell.identifier,
        for: indexPath) as? PaymentHeaderMethodCollectionViewCell else {
        return UICollectionViewCell()
      }

      return cell
   
    case .paymentMethod:
      guard let cell = collectionView.dequeueReusableCell(
        withReuseIdentifier: MethodCollectionViewCell.identifier,
        for: indexPath) as? MethodCollectionViewCell else {
        return UICollectionViewCell()
      }
      
      cell.configure(with: methods[indexPath.row])
      return cell
    
    case .continueBtn:
      guard let cell = collectionView.dequeueReusableCell(
        withReuseIdentifier: PaymentButtonsCollectionViewCell.identifier,
        for: indexPath) as? PaymentButtonsCollectionViewCell else {
        return UICollectionViewCell()
      }
      
      cell.delegate = self
      return cell
    }
  }
  
  override func collectionView(_ collectionView: UICollectionView,
                               viewForSupplementaryElementOfKind kind: String,
                               at indexPath: IndexPath) -> UICollectionReusableView {
    
    guard let header = collectionView.dequeueReusableSupplementaryView(
      ofKind: kind,
      withReuseIdentifier: HeaderSecondSectionCollectionViewCell.identifier,
      for: indexPath) as? HeaderSecondSectionCollectionViewCell, kind == UICollectionView.elementKindSectionHeader else {
      return UICollectionReusableView()
    }
    header.configure(with: titleMethodPayment)
    return header
  }
  
}

extension PaymentMethodCollectionViewController: PaymentButtonsCollectionViewCellDelegate {

    // MARK: - PAGO VIRTUAL

    func onVirtualPaymentPressed() {
        coordinator?.goToFillCardInformationPaymentMethod()
    }

    // MARK: - PAGO PRESENCIAL

    func onPhysicalPaymentPressed() {
        registerCashPayment()
    }

    // MARK: - REGISTRAR PAGO EN EFECTIVO

    @MainActor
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

        guard appointmentId > 0 else {

            showPaymentError(
                "No se encontró la cita."
            )

            return
        }

        let sessionIdentifier = SessionManager.shared.sessionIdentifier

        let requestedAppointmentId = appointmentId

        isCreatingCashPayment = true

        view.isUserInteractionEnabled = false

        navigationController?
            .navigationBar.isUserInteractionEnabled = false

        navigationController?.isModalInPresentation = true

        let payment = PaymentCreateModel(
            appointmentId: requestedAppointmentId,
            paymentMethod: PaymentMethod.cash.rawValue
        )

        Task { @MainActor [weak self] in

            guard let self = self else {

                return
            }

            do {

                let response = try await APICaller.shared
                    .registerPayment(
                        payment: payment
                    )

                self.finishCashPayment()

                // Comprobar que la sesión no haya cambiado

                guard SessionManager.shared.sessionIdentifier ==
                        sessionIdentifier,
                      SessionManager.shared.clientId == clientId else {

                    return
                }

                // Validar cita asociada al pago

                guard let responseAppointmentId = response.appointmentId,
                      responseAppointmentId == requestedAppointmentId else {

                    throw APIError.invalidResponse
                }

                // Validar método de pago

                guard response.paymentMethod ==
                        PaymentMethod.cash.rawValue else {

                    throw APIError.invalidResponse
                }

                // Validar estado devuelto por FastAPI

                guard response.paymentStatus ==
                        PaymentStatus.pendingInPerson.rawValue else {

                    throw APIError.invalidResponse
                }

                // Validar importe

                guard response.amount > 0,
                      let pendingAmount = Int(exactly: response.amount) else {

                    throw APIError.invalidResponse
                }

                print("Pago registrado:", response.idPayment)

                print("Cita asociada:", responseAppointmentId)

                print("Valor pendiente:", pendingAmount)

                print("Estado:", response.paymentStatus)

                // Mostrar información de pago presencial

                self.coordinator?.goToPendingCashPayment(
                    appointmentId: responseAppointmentId,
                    pendingAmount: pendingAmount
                )

            } catch {

                self.finishCashPayment()

                guard SessionManager.shared.sessionIdentifier ==
                        sessionIdentifier,
                      SessionManager.shared.clientId == clientId,
                      self.viewIfLoaded?.window != nil else {

                    return
                }

                self.showPaymentError(
                    error.localizedDescription
                )
            }
        }
    }

    // MARK: - RESTABLECER INTERFAZ

    @MainActor
    private func finishCashPayment() {

        isCreatingCashPayment = false

        view.isUserInteractionEnabled = true

        navigationController?
            .navigationBar.isUserInteractionEnabled = true

        navigationController?.isModalInPresentation = false
    }

    // MARK: - MOSTRAR ERROR

    private func showPaymentError(
        _ message: String
    ) {

        let alert = UIAlertController(
            title: "Pago presencial",
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(
                title: "Aceptar",
                style: .default
            )
        )

        present(
            alert,
            animated: true
        )
    }
}
