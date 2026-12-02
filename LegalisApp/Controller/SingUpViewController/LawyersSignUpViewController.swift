//
//  LawyersSignUpViewController.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 5/5/26.
//

import UIKit
import SafariServices

enum TextFieldValidation {
  case emptyFields
  case invalidName
  case invalidEmail
  case invalidPassword
  case invalidNumberOfDocument
  case invalidNumberOfCellPhone
  case success
}

class LawyersSignUpViewController: CoreCollectionViewController {
  
  //AGREGAMOS LA REFERENCIA AL COORDINADOR AQUÍ
  weak var coordinator: LawyerCoordinator?
  private var isRegistering = false
  
  private let gendersOptions = ["Ninguno","Masculino", "Femenino"]
  //private let practiceType = ["Ninguno","Independiente", "Bufete o Empresa"]
  
  let lawyersSignUpView = LawyersSignUpView()
  
  
  override func loadView() {
    super.loadView()
    
    view = lawyersSignUpView
  }
  
    override func viewDidLoad() {
        super.viewDidLoad()
      view.backgroundColor = .systemGray6
      
      
      configuringDelegatesAndDataSources()
      actionsforSelectingSexToolBar()
      closeNavActionButton()
    }

  //MARK: - Delegates & Data sources
  private func configuringDelegatesAndDataSources() {
    lawyersSignUpView.delegate = self
    
    //Pickers view
    lawyersSignUpView.sexPickerView.delegate = self
    lawyersSignUpView.sexPickerView.dataSource = self
    
//    lawyersSignUpView.practiceTypePickerView.delegate = self
//    lawyersSignUpView.practiceTypePickerView.dataSource = self
    
    // TextFields to block manual typing
    lawyersSignUpView.textFields[5].delegate = self
//    lawyersSignUpView.textFields[6].delegate = self
    
    //html delegate
    lawyersSignUpView.htmlTextView.delegate = self
  }
    
    
  //MARK: - actionButton for close signUp view
  func closeNavActionButton() {

      lawyersSignUpView.onCloseNavBtnTapped = { [weak self] in
          guard let self = self,
                !self.isRegistering else {
              return
          }
          self.dismiss(animated: true)
      }
  }
  
}


//MARK: - delegates & data sources protocols' methods
extension LawyersSignUpViewController: UIPickerViewDelegate, UIPickerViewDataSource {
  //MARK: - DATA SOURCE
    //returns de columns that the pickerView should display
  func numberOfComponents(in pickerView: UIPickerView) -> Int {
    return 1
  }
  
  //Returns the numbers of rows that should be displayed in the columns
  func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
    //if pickerView == lawyersSignUpView.sexPickerView {
      return gendersOptions.count
    //}
    //return practiceType.count 
  }
  
  //MARK: - DELEGATES
  
  func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
    //gendersOptions[row]
    //if pickerView == lawyersSignUpView.sexPickerView {
      return gendersOptions[row]
    //}
    //return practiceType[row]
  }
  
  func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
    if pickerView == lawyersSignUpView.sexPickerView {
      lawyersSignUpView.textFields[5].text = gendersOptions[row]
      
    }
    
//    if pickerView == lawyersSignUpView.practiceTypePickerView {
//      lawyersSignUpView.textFields[6].text = practiceType[row]
//    }
  }
}


//MARK: - textField delegate
//method to prevent users to type in the textfield
extension LawyersSignUpViewController: UITextFieldDelegate {
  
  func textField(_ textField: UITextField,
                 shouldChangeCharactersIn range: NSRange,
                 replacementString string: String) -> Bool {
    return false
  }
}

//MARK: - TextView Delegate
extension LawyersSignUpViewController: UITextViewDelegate {
  
  func textView(_ textView: UITextView,
                shouldInteractWith URL: URL,
                in characterRange: NSRange,
                interaction: UITextItemInteraction) -> Bool {
   
    let safariVC = SFSafariViewController(url: URL)
    present(safariVC, animated: true)
    
    return false
  }
}

//MARK: - Actions for the toolbars in PickerViews
extension LawyersSignUpViewController: LawyersSignUpViewDelegate {
  //Name field
  func onDoneNameBtnPressed() {
    self.lawyersSignUpView.textFields[0].endEditing(true)
  }
  
  
  func onCancelNameBtnPressed() {
    self.lawyersSignUpView.textFields[0].text = nil
    self.lawyersSignUpView.textFields[0].endEditing(true)
  }
  
  //document field
  func onDoneDocumentBtnTapped() {
    self.lawyersSignUpView.textFields[1].endEditing(true)
  }
  
  func onCancelDocumentBtnTapped() {
    self.lawyersSignUpView.textFields[1].text = nil
    self.lawyersSignUpView.textFields[1].endEditing(true)
  }
  
  //phone number field
  func onDonePhoneNumberBtnTapped() {
    self.lawyersSignUpView.textFields[2].endEditing(true)
  }
  
  func onCancelPhoneNumberBtnTapped() {
    self.lawyersSignUpView.textFields[2].text = nil
    self.lawyersSignUpView.textFields[2].endEditing(true)
  }
  
  //email field
  func onDoneEmailBtnTapped() {
    self.lawyersSignUpView.textFields[3].endEditing(true)
  }
  
  func onCancelEmailBtnTapped() {
    self.lawyersSignUpView.textFields[3].text = nil
    self.lawyersSignUpView.textFields[3].endEditing(true)
  }
  
  //password field
  func onDonePasswordBtnTapped() {
    self.lawyersSignUpView.textFields[4].endEditing(true)
  }
  
  func onCancelPasswordBtnTapped() {
    self.lawyersSignUpView.textFields[4].text = nil
    self.lawyersSignUpView.textFields[4].endEditing(true)
  }
  
  
  // MARK: - Actions to select sex or gender pickerView
  func actionsforSelectingSexToolBar() {
    
    lawyersSignUpView.onDoneSelectingSexTapped = { [weak self] in
      self?.lawyersSignUpView.textFields[5].endEditing(true)
    }
    
    lawyersSignUpView.onCancelSelectingSexTapped = { [weak self] in
      self?.lawyersSignUpView.textFields[5].text = nil
      self?.lawyersSignUpView.textFields[5].endEditing(true)
      
    }
  }
  
  //MARK: - Actions for the type Of practice pickerView
//  func onDoneBtnTypeOfPracticePressed() {
//    self.lawyersSignUpView.textFields[6].endEditing(true)
//  }
//  
//  func onCancelBtnTypeOfPracticePressed() {
//    self.lawyersSignUpView.textFields[6].text = nil
//    self.lawyersSignUpView.textFields[6].endEditing(true)
//  }
 
  //MARK: - SignUp Btn
  func onSignUpBtnTapped(with userType: UserType) {
    //collectiong info of users
    //validation to push to homeViewController
      //validate that fields "name, document, mobile num, email, password are filled as obligation and they fulfill the format
        //validate that fields are not void
        //1) validate number of document is a number
        //2) validate mobile number is numbers
        //3) validate the email as test@test.com
        //4) validate the password as min 1 lowercase, 1 uppercase, one number, 1 special character, min 8 characters
      //validate optional field sex and typeOfpractice as optionals, there is not obligation to select them
    let credentialsExtracted = extractionOfCredentials()
    let credentialsValidation = CredentialsValidator.validateCredentials(credentials: credentialsExtracted)
    
    switch credentialsValidation {
      case .emptyFields:
      
        let alertEmptyFields = Utilities.creatingAlerts(
          style: .default,
          titleAction: "Llenar todos los campos",
          titleAlert: "ERROR, CAMPOS VACÍOS",
          message: "Tienes campos vacíos. Por favor llena todos los campos.",
          preferredStyle: .alert)
      
        self.present(alertEmptyFields, animated: true)
      
        lawyersSignUpView.textFieldsStack.backgroundColor = .systemRed.withAlphaComponent(0.3)
      
      case .invalidName:
   
        let alertInvalidName = Utilities.creatingAlerts(
          style: .default,
          titleAction: "Volver a intentar",
          titleAlert: "NOMBRE INCORRECTO",
          message: "El nombre que escribiste no es válido, por favor intentalo de nuevo.",
          preferredStyle: .alert)
      
        self.present(alertInvalidName, animated: true)
      
      //update the field's background to red
        lawyersSignUpView.textFields[0].backgroundColor = .systemRed.withAlphaComponent(0.3)
        
    case .invalidNumberOfDocument:
        
      let alertDocument = Utilities.creatingAlerts(
        style: .default,
        titleAction: "Volver a escribir",
        titleAlert: "Nº DE DOCUMENTO INCORRECTO",
        message: "Nº de documento incorrecto. Por favor, vuelve a intentarlo.",
        preferredStyle: .alert)
    
      self.present(alertDocument, animated: true)
      
      lawyersSignUpView.textFields[1].backgroundColor = .systemRed.withAlphaComponent(0.3)
      
    case .invalidNumberOfCellPhone:
        
      let alertPhoneNumber = Utilities.creatingAlerts(
        style: .default,
        titleAction: "Volver a intentar",
        titleAlert: "NÚMERO DE CELULAR INCORRECTO",
        message: "El número que escribiste no es válido. Por favor, vuelve a escribirlo.",
        preferredStyle: .alert)
    
      self.present(alertPhoneNumber, animated: true)
      
      lawyersSignUpView.textFields[2].backgroundColor = .systemRed.withAlphaComponent(0.3)
      
      case .invalidEmail:
      
        let alertInvalidEmail = Utilities.creatingAlerts(
          style: .default,
          titleAction: "Volver a intentar",
          titleAlert: "CORREO INVALIDO",
          message: "Escribiste una dirección de correo no válida. Por favor, vuelve a escribir tu correo.",
          preferredStyle: .actionSheet)
      
        self.present(alertInvalidEmail, animated: true)
      
      lawyersSignUpView.textFields[3].backgroundColor = .systemRed.withAlphaComponent(0.3)
        
      case .invalidPassword:
      
        let alertInvalidPassword = Utilities.creatingAlerts(
          style: .default,
          titleAction: "Volver a escribir contraseña",
          titleAlert: "CONTRASEÑA INCORRECTA",
          message: """
                   Tu contraseña no es válida. Asegurate de que tu contraseña tenga por lo menos: \n
                   - 1 letra mayúscula \n
                   - 1 letra minúscula \n
                   - Un número \n
                   - Un símbolo (#-_*%$@?) \n
                   - Mínimo debes escribir 8 caracteres
                   """,
          preferredStyle: .actionSheet)
        
        self.present(alertInvalidPassword, animated: true)
      
      lawyersSignUpView.textFields[4].backgroundColor = .systemRed.withAlphaComponent(0.3)
      
      case .success:
      
      if userType == .lawyer {
        registerLawyer(credentials: credentialsExtracted, userType: userType)
      }
    }//switch end
  }//func onSignUp end
  
  //MARK: - Extracting credentials
  func extractionOfCredentials() -> ExtractingCredentialsModel {
    
    //collecting info of users
    let name = lawyersSignUpView.textFields[0].text ?? ""
    
    let documentNumber = lawyersSignUpView.textFields[1].text ?? ""
    let mobileNumber = lawyersSignUpView.textFields[2].text ?? ""
    let email = lawyersSignUpView.textFields[3].text ?? ""
        
    let password = lawyersSignUpView.textFields[4].text ?? ""
    
    let selectiongOfSex = lawyersSignUpView.sexPickerView.selectedRow(inComponent: 0)
    var sex: Sex? = nil
    
    
//    switch selectiongOfSex {
//    case 1:
//      sex = .male
//    case 2:
//      sex = .female
//    default:
//      sex = nil
//    }
    
    if selectiongOfSex == 0 {
      sex = nil
    } else if selectiongOfSex == 1 {
      sex = .male
    } else {
      sex = .female
    }
    
//    let selectionOfpracticeType = lawyersSignUpView.practiceTypePickerView.selectedRow(inComponent: 0)
//
//    var practiceType: PracticeType? = nil
//
//    switch selectionOfpracticeType {
//      case 0:
//        practiceType = PracticeType.none
//      case 1:
//        practiceType = .independent
//      case 2:
//        practiceType = .employee
//      default:
//        practiceType = nil
//    }
    
   return ExtractingCredentialsModel(name: name,
                                     numberOfDocument: documentNumber,
                                     mobileNumber: mobileNumber,
                                     email: email,
                                     password: password,
                                     sex: sex
                                     //practiceType: practiceType
                                    )
  }
  
}

extension LawyersSignUpViewController {

  @MainActor
  private func finishRegistration() {

      isRegistering = false
      view.isUserInteractionEnabled = true

  }
  
    // MARK: - REGISTER LAWYER
    private func registerLawyer(credentials: ExtractingCredentialsModel, userType: UserType) {

        guard !isRegistering else {
            return
        }

        let sexValue: String?

        switch credentials.sex {

        case .male:

            sexValue = "male"

        case .female:

            sexValue = "female"

        case .none:

            sexValue = nil

        }

        let newLawyer = UserRegistrationModel(
            name: credentials.name,
            email: credentials.email,
            password: credentials.password,
            identityCard: credentials.numberOfDocument,
            phoneNumber: credentials.mobileNumber,
            sex: sexValue,
            accountType: "lawyer"
        )

        let loginCredentials = LoginRequestModel(
            email: credentials.email,
            password: credentials.password
        )

        view.endEditing(true)

        isRegistering = true

        view.isUserInteractionEnabled = false

        Task { @MainActor [weak self] in

            guard let self = self else {
                return
            }

            // MARK: - REGISTRAR USUARIO
            let registeredUser: UserModel

            do {

                registeredUser = try await APICaller.shared.registerUser(
                    user: newLawyer
                )

                AppPreferences.markAccountAsRegistered()

                print("Abogado registrado correctamente")
                print("ID: \(registeredUser.id)")

            } catch {

              self.finishRegistration()
              
              let alert = Utilities.creatingAlerts(
                    style: .default,
                    titleAction: "Aceptar",
                    titleAlert: "Error en el registro",
                    message: error.localizedDescription,
                    preferredStyle: .alert
              )

                self.present(alert, animated: true)

                return

            }

            // MARK: - AUTENTICACIÓN AUTOMÁTICA

            do {

                let profile = try await APICaller.shared.authenticateRegisteredUser(
                    user: registeredUser,
                    credentials: loginCredentials
                )

                self.lawyersSignUpView.textFields[4].text = nil

                print("Abogado autenticado correctamente")
                print("ID activo: \(profile.user.id)")

                self.finishRegistration()
              
                self.coordinator?.userDidSignUpSuccessfully(userID: profile.user.id)

            } catch {

                SessionManager.shared.logout()

                self.lawyersSignUpView.textFields[4].text = nil
                self.finishRegistration()
                self.showRegistrationLoginAlert()

            }

        }

    }

    // MARK: - REGISTRO EXITOSO SIN AUTENTICACIÓN
    private func showRegistrationLoginAlert() {

        let alert = UIAlertController(
            title: "Registro exitoso",
            message: """
            Tu cuenta fue creada correctamente, pero no fue posible iniciar sesión automáticamente. Ingresa con tu correo y contraseña.
            """,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(
                title: "Iniciar sesión",
                style: .default
            ) { [weak self] _ in

                self?.coordinator?.registrationRequiresLogin()

            }
        )

        present(alert, animated: true)

    }

}
