
//
//  APIEndpoint.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 9/11/26.
//

import Foundation

enum APIEndopoint {

    static let baseURL = "http://127.0.0.1:8000"

    static let users = "\(baseURL)/users/"
    static let login = "\(baseURL)/users/login"
    static let createProfile = "\(baseURL)/users/profiles"

    static let appointments = "\(baseURL)/appointments/"
    static let payments = "\(baseURL)/payments/"
    static let lawyers = "\(baseURL)/lawyers/"
    static let clients = "\(baseURL)/clients/"

    // MARK: - CONFIRMAR PAGO EN EFECTIVO

    static func confirmCashPayment(
        paymentId: Int
    ) -> String {

        "\(baseURL)/payments/\(paymentId)/confirm-cash"
    }

    // MARK: - DISPONIBILIDAD DEL ABOGADO

    static func lawyerAvailability(
        lawyerId: Int,
        date: String,
        excludeAppointmentId: Int? = nil
    ) -> String {

        var endpoint =
            "\(baseURL)/lawyer-schedules/availability/\(lawyerId)?target_date=\(date)"

        if let excludeAppointmentId = excludeAppointmentId {

            endpoint += "&exclude_appointment_id=\(excludeAppointmentId)"
        }

        return endpoint
    }

    // MARK: - HORARIOS SEMANALES

    static func lawyerSchedules(
        lawyerId: Int
    ) -> String {

        "\(baseURL)/lawyer-schedules/lawyer/\(lawyerId)"
    }

    // MARK: - FESTIVOS COLOMBIANOS

    static func colombianHolidays(
        year: Int,
        month: Int
    ) -> String {

        "\(baseURL)/lawyer-schedules/holidays/\(year)/\(month)"
    }
}
