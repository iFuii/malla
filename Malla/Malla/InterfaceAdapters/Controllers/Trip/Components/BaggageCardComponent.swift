//
//  BaggageCardComponent.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 29/11/26.
//

/*
 ============================================================================
  COMO IMPLEMENTAR ESTE COMPONENTE NAS SUAS TELAS:

  Para exibir o card de uma bagagem, instancie `BaggageCardComponent` passando:
  - `imageName`: o nome do asset da mala (ex.: "MediumBaggage", "LargeBaggage")
  - `name`: o título definido pelo usuário ou sistema (ex.: "Mala 1")
  - `liters`: o case do enum `LitersModel` (`.s`, `.m`, `.l` ou `.xl`)

 Uso individual (ex.: dentro de uma HStack ou VStack):
     BaggageCardComponent(
         imageName: "LargeBaggage",
         name: "Mala 1",
         liters: .l
     )
 
 */
import SwiftUI

struct BaggageCardComponent: View {
    let imageName: String
    let name: String
    let liters: LitersModel // <-- Propriedade que recebe o valor (.s, .m, .l, .xl)

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)

                Image(imageName)
                    .resizable()
                    .scaledToFit()
                    .padding(24)
            }
            .frame(width: 170, height: 170)

            VStack(spacing: 2) {
                Text(name)
                    .font(.system(.headline, design: .serif, weight: .bold))
                    .foregroundStyle(Color(red: 0.06, green: 0.14, blue: 0.13))
                    .lineLimit(1)

                // Use `liters.formattedLabel` para "M - 40L"
                // ou `liters.rawValue` para apenas "40L"
//                Text(liters.formattedLabel)
//                    .font(.caption)
//                    .fontWeight(.medium)
//                    .foregroundStyle(Color(red: 0.22, green: 0.36, blue: 0.29))
            }
        }
        .frame(width: 170)
    }
}

#Preview("Card Individual") {
    ZStack {
        Color(red: 0.96, green: 0.95, blue: 0.93)
            .ignoresSafeArea()

        BaggageCardComponent(
            imageName: "LargeBaggage",
            name: "Mala 1",
            liters: .l
        )
    }
}

#Preview("Variações de Tamanho") {
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    ZStack {
        Color(red: 0.96, green: 0.95, blue: 0.93)
            .ignoresSafeArea()

        LazyVGrid(columns: columns, spacing: 20) {
            BaggageCardComponent(
                imageName: "SmallBaggage",
                name: "Mala de Bordo",
                liters: .s
            )

            BaggageCardComponent(
                imageName: "MediumBaggage",
                name: "Mala Média",
                liters: .m
            )

            BaggageCardComponent(
                imageName: "LargeBaggage",
                name: "Mala Grande",
                liters: .l
            )

            BaggageCardComponent(
                imageName: "ExtraLargeBaggage",
                name: "Mala Extra Grande",
                liters: .xl
            )
        }
        .padding(16)
    }
}
