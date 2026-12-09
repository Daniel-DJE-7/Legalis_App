
//
//  PaymentModel.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 20/11/26.
//

import Foundation

// MARK: - MÉTODOS DE PAGO

enum PaymentMethod: String, Codable {

    case creditCard = "tarjeta de credito"
    case debitCard = "tarjeta debito"
    case cash = "efectivo"
}

// MARK: - ESTADOS DE PAGO

enum PaymentStatus: String, Codable {

    case pending = "pago pendiente"
    case approved = "pago aprobado"
    case declined = "pago rechazado"
    case reimbursed = "pago reembolsado"
    case pendingInPerson = "pendiente de pago presencial"
    case processing = "procesando pago"
    case cancelled = "pago cancelado"
    case none = "none"
}

// MARK: - CREAR PAGO

struct PaymentCreateModel: Encodable {

    let appointmentId: Int
    let paymentMethod: String
}

// MARK: - RESPUESTA DEL PAGO

struct PaymentResponseModel: Decodable {

    let idPayment: Int
    let appointmentId: Int?
    let paymentMethod: String
    let date: Date
    let amount: Double
    let paymentStatus: String
}
