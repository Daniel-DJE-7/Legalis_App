//
//  AppointmentAPIModel.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 24/11/26.
//

import Foundation

// MARK: - CONTRATACIÓN TEMPORAL

struct AppointmentDraftModel {

    let idClient: Int
    let idLawyer: Int
    let lawyerName: String

    let startTime: Date
    let finalHour: Date
    let durationHours: Int

    let modality: String
    let hourlyRate: Int

    let sessionIdentifier: UUID

    var price: Int {
        hourlyRate * durationHours
    }

    @MainActor
    var isValid: Bool {

        SessionManager.shared.clientId == idClient &&
        SessionManager.shared.sessionIdentifier == sessionIdentifier &&
        idLawyer > 0 &&
        durationHours > 0 &&
        hourlyRate > 0 &&
        startTime > Date() &&
        finalHour > startTime &&
        (modality == "VIRTUAL" || modality == "IN_PERSON")
    }
}

// MARK: - CONTRATAR CITA Y REGISTRAR PAGO

struct AppointmentCreateModel: Encodable {

    let startTime: Date
    let durationHours: Int
    let modality: String
    let idLawyer: Int

    let paymentMethod: String
    let expectedPrice: Int
}

// MARK: - ACTUALIZAR O REAGENDAR CITA

struct AppointmentUpdateModel: Encodable {

    var startTime: Date? = nil

    var durationHours: Int? = nil

    var modality: String? = nil

    var appointmentStatus: String? = nil
}

// MARK: - RESPUESTA COMPLETA DE UNA CITA

struct AppointmentResponseModel: Decodable {

    let idAppointment: Int

    let startTime: Date

    let finalHour: Date

    let durationHours: Int

    let price: Int

    let bookedHourlyRate: Int

    let modality: String

    let appointmentStatus: String

    let urlConference: String?

    let idLawyer: Int

    let idClient: Int

    let client: AppointmentClientResponseModel?

    let lawyer: AppointmentLawyerResponseModel?

    let payments: [PaymentResponseModel]

    let review: AppointmentReviewResponseModel?
}

// MARK: - INFORMACIÓN DEL PARTICIPANTE

struct AppointmentParticipantModel: Decodable {

    let id: Int

    let name: String

    let accountType: String
}

// MARK: - CLIENTE DE LA CITA

struct AppointmentClientResponseModel: Decodable {

    let idClient: Int

    let user: AppointmentParticipantModel
}

// MARK: - ABOGADO DE LA CITA

struct AppointmentLawyerResponseModel: Decodable {

    let idLawyer: Int

    let schooling: String?

    let typeExcersise: String?

    let company: String?

    let hourlyRate: Int?

    let user: AppointmentParticipantModel
}

// MARK: - CALIFICACIÓN DE LA CITA

struct AppointmentReviewResponseModel: Decodable {

    let idReview: Int

    let idAppointment: Int

    let rate: Int

    let raitingDescription: String?
}
