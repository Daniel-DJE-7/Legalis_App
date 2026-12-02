//
//  ClientMyAccountViewController.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 17/7/26.
//

import UIKit

class ClientMyAccountViewController: CoreCollectionViewController {

  weak var coordinator: MyAccountClientCoordinator?
  var userID: Int?
  var currentUserName = "Usuario"
  var currentUserEmail = ""
  
    override func viewDidLoad() {
        super.viewDidLoad()
      collectionView.backgroundColor = .systemGray6
      
      registerCells()
      configureLayout()
    }
  
  override func viewWillAppear(_ animated: Bool) {

      super.viewWillAppear(animated)

      navigationController?.setNavigationBarHidden(
          false,
          animated: animated
      )

      setUpNavBar()

  }
    
  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    
    collectionView.frame = view.bounds
  }

  // MARK: - SET UP NAVIGATION BAR
  private func setUpNavBar() {

      // Logo de Legalis

      let logoImageNav = UIImageView(
          image: UIImage(named: "logoHorizontal")
      )

      logoImageNav.contentMode = .scaleAspectFit

      logoImageNav.translatesAutoresizingMaskIntoConstraints = false

      navigationItem.leftBarButtonItem = UIBarButtonItem(
          customView: logoImageNav
      )

      // Botón de perfiles

      let personBtn = UIButton(type: .system)

      personBtn.setImage(
          UIImage(named: "personGray"),
          for: .normal
      )

      personBtn.imageView?.contentMode = .scaleAspectFit

      personBtn.translatesAutoresizingMaskIntoConstraints = false

      // Menú desplegable

      personBtn.menu = ProfileMenuBuilder.makeMenu(

          onProfileSelected: { [weak self] userId in

              self?.coordinator?.switchProfile(
                  userId: userId
              )
          },

          onCreateProfile: { [weak self] accountType in

              guard let self = self else {

                  return
              }

              self.coordinator?.createProfile(
                  accountType: accountType,
                  from: self
              )
          }
      )

      personBtn.showsMenuAsPrimaryAction = true

      personBtn.isEnabled = SessionManager.shared.isAuthenticated

      navigationItem.rightBarButtonItem = UIBarButtonItem(
          customView: personBtn
      )

      NSLayoutConstraint.activate([

          logoImageNav.widthAnchor.constraint(
              equalToConstant: 120
          ),

          logoImageNav.heightAnchor.constraint(
              equalToConstant: 40
          ),

          personBtn.widthAnchor.constraint(
              equalToConstant: 32
          ),

          personBtn.heightAnchor.constraint(
              equalToConstant: 32
          )
      ])
  }
  
  // MARK: - CONFIRMAR CIERRE DE SESIÓN
  private func showLogoutConfirmation() {

      let alert = UIAlertController(
          title: "Cerrar sesión",
          message: "¿Estás seguro de que deseas cerrar sesión?",
          preferredStyle: .alert
      )

      let cancelAction = UIAlertAction(
          title: "Cancelar",
          style: .cancel
      )

      let logoutAction = UIAlertAction(
          title: "Cerrar sesión",
          style: .destructive
      ) { [weak self] _ in

          self?.coordinator?.logout()

      }

      alert.addAction(cancelAction)

      alert.addAction(logoutAction)

      present(alert, animated: true)

  }
  
  
  //MARK: - REGISTER CELLS
  func registerCells() {
    collectionView.register(MyAccountPhotoCollectionViewCell.self, forCellWithReuseIdentifier: MyAccountPhotoCollectionViewCell.identifier)
   
    collectionView.register(LawCategoriesCollectionViewCell.self, forCellWithReuseIdentifier: LawCategoriesCollectionViewCell.identifier)
    
    collectionView.register(HeaderSecondSectionCollectionViewCell.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: HeaderSecondSectionCollectionViewCell.identifier)
  }
  
  //MARK: - LAYOUT OF COLLECTION VIEW
  func configureLayout() {
    let layout = UICollectionViewCompositionalLayout { sectionIndex, _ -> NSCollectionLayoutSection in
      return self.createSectionLayout(section: sectionIndex)
    }
    collectionView.setCollectionViewLayout(layout, animated: false)
    
  }
  
  func createMenuSection(itemCount: Int) -> NSCollectionLayoutSection {

      let item = NSCollectionLayoutItem(
          layoutSize: NSCollectionLayoutSize(
              widthDimension: .fractionalWidth(1),
              heightDimension: .absolute(44)
          )
      )

      let group = NSCollectionLayoutGroup.vertical(
          layoutSize: NSCollectionLayoutSize(
              widthDimension: .fractionalWidth(1),
              heightDimension: .absolute(CGFloat(itemCount) * 44)
          ),
          subitem: item,
          count: itemCount
      )

      group.contentInsets = NSDirectionalEdgeInsets(
          top: 0,
          leading: 15,
          bottom: 0,
          trailing: 15
      )

      let section = NSCollectionLayoutSection(group: group)
      section.contentInsets = NSDirectionalEdgeInsets(
          top: 0,
          leading: 0,
          bottom: 20,
          trailing: 0
      )

      return section
  }
  
  
  func createSectionLayout(section: Int) -> NSCollectionLayoutSection {
    
    let header = [
      NSCollectionLayoutBoundarySupplementaryItem(
        layoutSize: NSCollectionLayoutSize(
          widthDimension: .fractionalWidth(1),
          heightDimension: .absolute(25)
        ),
        elementKind: UICollectionView.elementKindSectionHeader,
        alignment: .topLeading
      )
    ]
    
    guard let section = SectionMyAccount(rawValue: section) else {
      return createSectionLayout(section: 1)
    }
    
    switch section {
      
      //MARK: - Profile photo section
    case .profilePhoto:
        //firstItem
          let firstItem = NSCollectionLayoutItem(
            layoutSize: NSCollectionLayoutSize(
              widthDimension: .fractionalWidth(1),
              heightDimension: .estimated(240)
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
    
      //MARK: - Configuration Menu
    case .personalConfiguation:
      let section = createMenuSection(itemCount: 2)
      section.boundarySupplementaryItems = header
      
      return section
      //MARK: - configuration section
    case .settings:
      let section = createMenuSection(itemCount: 4)

      section.boundarySupplementaryItems = header

      return section
      //MARK: - logout section
    case .logout:

      let section =  createMenuSection(itemCount: 1)
      
      return section
      
    }//end switch
  }
  
}
   
//MARK: - DELEGATES
extension ClientMyAccountViewController: UICollectionViewDelegateFlowLayout {
  
  
  override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {

      collectionView.deselectItem(at: indexPath, animated: true)

      guard let section = SectionMyAccount(
          rawValue: indexPath.section
      ) else {

          return

      }

      switch section {

      case .logout:

          showLogoutConfirmation()

      default:

          break

      }

  }
  
  override func numberOfSections(in collectionView: UICollectionView) -> Int {
    return SectionMyAccount.allCases.count
  }
  
  override func collectionView(_ collectionView: UICollectionView,
                               numberOfItemsInSection section: Int) -> Int {
    guard let section = SectionMyAccount(rawValue: section) else { return 0 }
    switch section {
    case .profilePhoto:
      return 1
    case .personalConfiguation:
      return 2
    case .settings:
      return 4
    case .logout:
      return 1
    }
  }
  
  override func collectionView(_ collectionView: UICollectionView,
                               cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
    guard let section = SectionMyAccount(rawValue: indexPath.section) else {
      return UICollectionViewCell()
    }
    switch section {
    case .profilePhoto:
      guard let cell = collectionView.dequeueReusableCell(
        withReuseIdentifier: MyAccountPhotoCollectionViewCell.identifier,
        for: indexPath) as? MyAccountPhotoCollectionViewCell else {
          return UICollectionViewCell()
      }
      cell.configure(name: currentUserName, email: currentUserEmail)
      return cell
   
    case .personalConfiguation, .settings, .logout:
      guard let cell = collectionView.dequeueReusableCell(
        withReuseIdentifier: LawCategoriesCollectionViewCell.identifier,
        for: indexPath) as? LawCategoriesCollectionViewCell else {
        return UICollectionViewCell()
      }
      cell.backgroundColor = .white
      cell.layer.borderColor = #colorLiteral(red: 0.8039215803, green: 0.8039215803, blue: 0.8039215803, alpha: 1)
      cell.layer.borderWidth = 1
      
    
      switch section {
      
      case .personalConfiguation:
        
        cell.configure(categories: person[indexPath.row])
        
      case .settings:

        cell.configure(categories: settings[indexPath.row])
        
      case .logout:
        
        cell.configure(categories: logout)
      
      case .profilePhoto:
        break
      }
      return cell
    }
    
  }
  
  override func collectionView(_ collectionView: UICollectionView,
                               viewForSupplementaryElementOfKind kind: String,
                               at indexPath: IndexPath) -> UICollectionReusableView {
    
    guard let header = collectionView.dequeueReusableSupplementaryView(
      ofKind: kind,
      withReuseIdentifier: HeaderSecondSectionCollectionViewCell.identifier,
      for: indexPath) as? HeaderSecondSectionCollectionViewCell,
            kind == UICollectionView.elementKindSectionHeader else {
      return UICollectionReusableView()
    }
    guard let section = SectionMyAccount(rawValue: indexPath.section) else {
      return header
    }
    
    switch section {
      
    case .personalConfiguation:
      header.configure(with: titleHeaderMenu[0])
    case .settings:
      header.configure(with: titleHeaderMenu[1])
    default:
      break
    }
    return header
  }
  
}


extension ClientMyAccountViewController {
  // MARK: - USER INFORMATION
  func configure(userID: Int) {

      self.userID = userID

      if let currentUser = SessionManager.shared.currentUser,
         currentUser.id == userID {

          currentUserName = currentUser.name

          currentUserEmail = currentUser.email

          if isViewLoaded {

              collectionView.reloadData()

          }

      } else {

          fetchUserInformation()

      }

  }
  
  private func fetchUserInformation() {
      guard let userID = userID else {
          print("No se recibió el ID del usuario")
          return
      }

      Task {
          do {
              let users = try await APICaller.shared.getUser()

              guard let currentUser = users.first(where: {$0.id == userID}) else {
                  print("No se encontró el usuario con ID: \(userID)")
                  return
              }

              await MainActor.run {
                  self.currentUserName = currentUser.name
                  self.currentUserEmail = currentUser.email

                  let indexPath = IndexPath(item: 0, section: 0)
                  self.collectionView.reloadItems(at: [indexPath])
              }

          } catch {
              print("Error al obtener los datos: \(error.localizedDescription)")
          }
      }
  }
                                            
}
