//
//  AppointmentClientCoordinator.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 8/9/26.
//

import UIKit

protocol AppointmentClientCoordinatorDelegate: AnyObject {

    func appointmentsCoordinatorDidRequestReSchedule(
        _ coordinator: AppointmentClientCoordinator
    )
}

class AppointmentClientCoordinator: Coordinator {

    var navigationController: UINavigationController?

    private var bookingCoordinator: BookingCoordinator?

    weak var delegate: AppointmentClientCoordinatorDelegate?

    init(
        navigationController: UINavigationController? = nil
    ) {

        self.navigationController = navigationController
    }

    // MARK: - START

    func start() {

        if let appointmentVC = navigationController?
            .viewControllers.first as? AppointmentNavItemCollectionViewController {

            appointmentVC.coordinator = self
        }
    }

    // MARK: - HISTORIAL DE CITAS

    func goToAppointmentHistory() {

        let historyVC =
            AppointmentHistoryCollectionViewController()

        historyVC.coordinator = self

        navigationController?.pushViewController(
            historyVC,
            animated: true
        )
    }

    // MARK: - REAGENDAR CITA

    func goToRescheduleAppointment(
        appointment: AppointmentResponseModel
    ) {

        let scheduleVC =
            AppointmentScheduleCollectionViewController()

        scheduleVC.lawyerId = appointment.idLawyer

        scheduleVC.appointmentToReschedule = appointment

        scheduleVC.onRescheduleSuccess = { [weak self] in

            guard let self = self else {

                return
            }

            self.navigationController?.popToRootViewController(
                animated: true
            )
        }

        navigationController?.pushViewController(
            scheduleVC,
            animated: true
        )
    }

    // MARK: - AGENDAR NUEVA CITA

    func goToSelectDate(lawyerId: Int) {

        let coordinator = BookingCoordinator(
            navigationController: navigationController
        )

        coordinator.delegate = self

        bookingCoordinator = coordinator

        coordinator.goToSelectDate(
            lawyerId: lawyerId
        )
    }
}

// MARK: - BOOKING COORDINATOR DELEGATE

extension AppointmentClientCoordinator:
    BookingCoordinatorDelegate {

    func bookingCoordinatorDidFinishWithSuccess(
        _ coordinator: BookingCoordinator
    ) {

        bookingCoordinator = nil

        delegate?.appointmentsCoordinatorDidRequestReSchedule(
            self
        )
    }
}
