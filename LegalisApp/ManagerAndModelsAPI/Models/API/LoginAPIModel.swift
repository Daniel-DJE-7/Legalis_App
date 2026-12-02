//
//  LoginAPIModel.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 25/11/26.
//

import Foundation

// MARK: - DATOS PARA INICIAR SESIÓN
struct LoginRequestModel: Encodable {
    let email: String
    let password: String
}

// MARK: - CREAR SEGUNDO PERFIL
struct SecondaryProfileCreateModel: Encodable {
    let accountType: String
}

// MARK: - PERFIL AUTENTICADO
struct AuthenticatedProfileModel: Decodable {
    let accessToken: String
    let tokenType: String
    let user: UserModel
}

// MARK: - RESPUESTA DEL INICIO DE SESIÓN
struct LoginResponseModel: Decodable {
    let idAccount: Int
    let primaryAccountType: String
    let primaryUserId: Int
    let requiresProfileSelection: Bool
    let profiles: [AuthenticatedProfileModel]
}
