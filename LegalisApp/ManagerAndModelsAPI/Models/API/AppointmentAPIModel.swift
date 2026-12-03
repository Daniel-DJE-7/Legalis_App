//
//  AppointmentAPIModel.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 24/11/26.
//

import Foundation

// MARK: - CREAR CITA

struct AppointmentCreateModel: Encodable {

    let startTime: Date
    let durationHours: Int
    let modality: String
    let idLawyer: Int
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
