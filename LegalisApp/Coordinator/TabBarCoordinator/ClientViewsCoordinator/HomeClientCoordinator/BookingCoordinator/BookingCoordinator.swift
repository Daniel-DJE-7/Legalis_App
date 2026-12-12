//
//  BookingCoordinator.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 11/9/26.
//

import UIKit

@MainActor
protocol BookingCoordinatorDelegate: AnyObject {

    func bookingCoordinatorDidFinishWithSuccess(
        _ coordinator: BookingCoordinator
    )
}

@MainActor
class BookingCoordinator: NSObject, Coordinator {

    // MARK: - PROPIEDADES

    var chilCoordinators: [Coordinator] = []

    var navigationController: UINavigationController?

    weak var delegate: BookingCoordinatorDelegate?

    var categorySelected: CategoriesModel?

    private var paymentSheetNavigation: UINavigationController?

    private var isClosingPaymentSheet = false

    // Contratación temporal en memoria.
    private(set) var appointmentDraft: AppointmentDraftModel?

    // Cita registrada realmente en PostgreSQL.
    private(set) var createdAppointment: AppointmentResponseModel?

    var appointmentId: Int? {
        createdAppointment?.idAppointment
    }

    // Notificar al calendario cuando se abandona la contratación.
    var onPaymentSheetClosed: (() -> Void)?

    // MARK: - INIT

    init(navigationController: UINavigationController?) {

        self.navigationController = navigationController

        super.init()
    }

    // MARK: - START

    func start() {

        let lawyerListVC =
            LawyersCategoriesListCollectionViewController()

        lawyerListVC.categories = categorySelected

        lawyerListVC.coordinator = self

        navigationController?.pushViewController(
            lawyerListVC,
            animated: true
        )
    }

    // MARK: - PERFIL DEL ABOGADO

    func goToLawyerDescriptionProfile(
        lawyer: LawyerResponseModel
    ) {

        let profileVC =
            ProfileLawyerCollectionViewController()

        profileVC.coordinator = self

        profileVC.lawyerId = lawyer.idLawyer

        profileVC.hourlyRate = lawyer.hourlyRate

        let formatter = NumberFormatter()

        formatter.numberStyle = .currency
        formatter.locale = Locale(identifier: "es_CO")
        formatter.currencyCode = "COP"
        formatter.maximumFractionDigits = 0
        formatter.minimumFractionDigits = 0

        let price: String

        if let hourlyRate = lawyer.hourlyRate {

            let formattedPrice = formatter.string(
                from: NSNumber(value: hourlyRate)
            ) ?? "\(hourlyRate) COP"

            price = "\(formattedPrice) / hora"

        } else {

            price = "Tarifa no configurada"
        }

        profileVC.personalInformation =
            LawyersPersonalProfile(

                card: LawyersCardsModel(
                    profileImage: UIImage(named: "abog"),
                    name: lawyer.user.name,
                    qualification: nil
                ),

                description:
                    lawyer.schooling ??
                    "Información no disponible",

                email: lawyer.user.email,

                price: price
            )

        navigationController?.pushViewController(
            profileVC,
            animated: true
        )
    }

    // MARK: - CALENDARIO DEL ABOGADO

    func goToSelectDate(lawyerId: Int) {

        guard SessionManager.shared.clientId != nil,
              lawyerId > 0,
              paymentSheetNavigation == nil else {

            return
        }

        clearBookingState()

        onPaymentSheetClosed = nil

        let scheduleVC =
            AppointmentScheduleCollectionViewController()

        scheduleVC.coordinator = self

        scheduleVC.lawyerId = lawyerId

        navigationController?.pushViewController(
            scheduleVC,
            animated: true
        )
    }

    // MARK: - PREPARAR CONTRATACIÓN TEMPORAL

    func prepareAppointment(
        _ draft: AppointmentDraftModel
    ) {

        guard draft.isValid,
              paymentSheetNavigation == nil,
              !isClosingPaymentSheet,
              let navigationController = navigationController,
              navigationController.presentedViewController == nil else {

            return
        }

        createdAppointment = nil

        appointmentDraft = draft

        goToPaymentSummary()
    }

    // MARK: - RESUMEN DEL PAGO

    func goToPaymentSummary() {

        guard let draft = appointmentDraft,
              draft.isValid,
              paymentSheetNavigation == nil,
              !isClosingPaymentSheet,
              let navigationController = navigationController,
              navigationController.presentedViewController == nil else {

            return
        }

        let paymentSummaryVC =
            PaymentSummaryCollectionViewController()

        paymentSummaryVC.coordinator = self

        let nav = UINavigationController(
            rootViewController: paymentSummaryVC
        )

        nav.modalPresentationStyle = .pageSheet

        if let sheet = nav.sheetPresentationController {

            sheet.detents = [
                .custom { context in
                    context.maximumDetentValue * 0.8
                }
            ]

            sheet.prefersScrollingExpandsWhenScrolledToEdge = true

            sheet.prefersGrabberVisible = true

            sheet.preferredCornerRadius = 30

            sheet.delegate = self
        }

        paymentSheetNavigation = nav

        navigationController.present(
            nav,
            animated: true
        )
    }

    // MARK: - SELECCIONAR MÉTODO DE PAGO

    func goToSelectPaymentMethod() {

        guard let draft = appointmentDraft,
              draft.isValid,
              createdAppointment == nil,
              !isClosingPaymentSheet,
              let paymentNavigation = paymentSheetNavigation,
              paymentNavigation.topViewController
                is PaymentSummaryCollectionViewController else {

            return
        }

        let selectPaymentMethodVC =
            PaymentMethodCollectionViewController()

        selectPaymentMethodVC.coordinator = self

        selectPaymentMethodVC.appointment = draft

        paymentNavigation.pushViewController(
            selectPaymentMethodVC,
            animated: true
        )
    }

    // MARK: - INFORMACIÓN DE LA TARJETA

    func goToFillCardInformationPaymentMethod(
        paymentMethod: PaymentMethod
    ) {

        guard paymentMethod == .creditCard ||
              paymentMethod == .debitCard else {

            return
        }

        guard let draft = appointmentDraft,
              draft.isValid,
              createdAppointment == nil,
              !isClosingPaymentSheet,
              let paymentNavigation = paymentSheetNavigation,
              paymentNavigation.topViewController
                is PaymentMethodCollectionViewController else {

            return
        }

        let cardPaymentInformationVC =
            CardDetailsCollectionViewController()

        cardPaymentInformationVC.coordinator = self

        cardPaymentInformationVC.appointment = draft

        cardPaymentInformationVC.paymentMethod = paymentMethod

        paymentNavigation.pushViewController(
            cardPaymentInformationVC,
            animated: true
        )
    }

    // MARK: - RECIBIR CITA Y PAGO REGISTRADOS

    @discardableResult
    func didCreateAppointment(
        _ appointment: AppointmentResponseModel
    ) -> Bool {

        guard let draft = appointmentDraft,

              SessionManager.shared.sessionIdentifier ==
                draft.sessionIdentifier,

              SessionManager.shared.clientId ==
                draft.idClient,

              appointment.idAppointment > 0,

              appointment.idClient == draft.idClient,

              appointment.idLawyer == draft.idLawyer,

              appointment.startTime == draft.startTime,

              appointment.finalHour == draft.finalHour,

              appointment.durationHours == draft.durationHours,

              appointment.modality == draft.modality,

              appointment.appointmentStatus == "PENDING",

              appointment.price == draft.price,

              appointment.bookedHourlyRate == draft.hourlyRate else {

            return false
        }

        createdAppointment = appointment

        appointmentDraft = nil

        return true
    }

    // MARK: - PAGO PRESENCIAL PENDIENTE

    func goToPendingCashPayment(
        appointmentId: Int,
        pendingAmount: Int
    ) {

        guard let appointment = createdAppointment,

              appointment.idAppointment == appointmentId,

              appointment.idClient ==
                SessionManager.shared.clientId,

              appointment.modality == "IN_PERSON",

              pendingAmount > 0,

              pendingAmount == appointment.price,

              appointment.payments.contains(where: {

                  $0.appointmentId == appointmentId &&

                  $0.paymentMethod ==
                    PaymentMethod.cash.rawValue &&

                  $0.paymentStatus ==
                    PaymentStatus.pendingInPerson.rawValue &&

                  $0.amount == Double(pendingAmount)

              }),

              let paymentNavigation = paymentSheetNavigation,

              paymentNavigation.topViewController
                is PaymentMethodCollectionViewController else {

            return
        }

        let vc =
            PendingCashPaymentCollectionViewController()

        vc.coordinator = self

        vc.appointmentId = appointmentId

        vc.pendingAmount = pendingAmount

        // Impedir regresar al formulario después de contratar.
        paymentNavigation
            .interactivePopGestureRecognizer?.isEnabled = false

        if let sheet =
            paymentNavigation.sheetPresentationController {

            sheet.animateChanges {

                sheet.detents = [.large()]

                sheet.selectedDetentIdentifier = .large
            }
        }

        paymentNavigation.setViewControllers(
            [vc],
            animated: true
        )
    }

    // MARK: - PAGO CON TARJETA EXITOSO

    func goToPayWithYourCardNowSuccessfull() {

        // Este flujo se utilizará cuando Nuvei esté integrado
        // y FastAPI confirme el pago aprobado.

        guard let appointment = createdAppointment,

              appointment.idClient ==
                SessionManager.shared.clientId,

              appointment.payments.contains(where: {

                  $0.appointmentId ==
                    appointment.idAppointment &&

                  (
                      $0.paymentMethod ==
                        PaymentMethod.creditCard.rawValue ||

                      $0.paymentMethod ==
                        PaymentMethod.debitCard.rawValue
                  ) &&

                  $0.paymentStatus == "pago aprobado"

              }),

              let paymentNavigation = paymentSheetNavigation else {

            return
        }

        let payNowVC =
            SuccessPaymentAppointmentCollectionViewController()

        payNowVC.coordinator = self

        paymentNavigation
            .interactivePopGestureRecognizer?.isEnabled = false

        paymentNavigation.setViewControllers(
            [payNowVC],
            animated: true
        )
    }

    // MARK: - CERRAR SHEET DE PAGO

    func closePaymentSheet() {

        guard let paymentNavigation = paymentSheetNavigation,

              !isClosingPaymentSheet,

              !paymentNavigation.isModalInPresentation else {

            return
        }

        isClosingPaymentSheet = true

        paymentNavigation.dismiss(
            animated: true
        ) { [weak self] in

            self?.finishPaymentSheet()
        }
    }

    // MARK: - IR A MIS CITAS

    func userDidTapGoToMyAppointments() {

        guard createdAppointment != nil else {

            return
        }

        closePaymentSheet()
    }

    // MARK: - FINALIZAR SHEET

    private func finishPaymentSheet() {

        guard paymentSheetNavigation != nil else {

            return
        }

        let wasAppointmentCreated =
            createdAppointment != nil

        let onClosed = onPaymentSheetClosed

        onPaymentSheetClosed = nil

        clearBookingState()

        if wasAppointmentCreated {

            // La cita existe en PostgreSQL.
            // No eliminarla ni cancelar su pago.

            delegate?.bookingCoordinatorDidFinishWithSuccess(
                self
            )

        } else {

            // Solo existía una contratación temporal.
            // Restablecer el calendario y su disponibilidad.

            onClosed?()
        }
    }

    // MARK: - LIMPIAR ESTADO EN MEMORIA

    private func clearBookingState() {

        appointmentDraft = nil

        createdAppointment = nil

        paymentSheetNavigation = nil

        isClosingPaymentSheet = false
    }
}

// MARK: - CIERRE INTERACTIVO DEL SHEET

extension BookingCoordinator:
    UISheetPresentationControllerDelegate {

    func presentationControllerShouldDismiss(
        _ presentationController: UIPresentationController
    ) -> Bool {

        guard let paymentNavigation = paymentSheetNavigation else {

            return false
        }

        return !isClosingPaymentSheet &&
               !paymentNavigation.isModalInPresentation
    }

    func presentationControllerDidDismiss(
        _ presentationController: UIPresentationController
    ) {

        guard let paymentNavigation = paymentSheetNavigation,

              presentationController.presentedViewController
                === paymentNavigation else {

            return
        }

        finishPaymentSheet()
    }
}

