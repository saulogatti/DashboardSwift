//
//  FormUser.swift
//  Dashboard
//
//  Created by Saulo Gatti on 10/12/26.
//

import SwiftUI

struct FormUserView: View {

    @State private var viewModel: FormUserModel
    init(viewModel: FormUserModel) {

        self.viewModel = viewModel
    }
    var body: some View {
        Form {

            TextField(text: $viewModel.userName, prompt: Text("Obrigatorio")) {
                Text("Usuario")
            }

            SecureField(
                text: $viewModel.password,
                prompt: Text("Obrigatorio")
            ) {
                Text("Senha")
            }

            SecureField(
                text: $viewModel.tokenKey,
                prompt: Text("Opcional")
            ) {
                Text("Token")
            }

        }
        .padding(.all, 20)

    }
}

#Preview {
    FormUserView(viewModel: FormUserModel())
}
