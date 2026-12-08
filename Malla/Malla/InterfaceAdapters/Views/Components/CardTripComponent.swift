//
//  CardTripComponent.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 27/11/26.
//
import SwiftUI

/// Card de viagem (lista "Minhas Viagens").
///
/// [ALTERADO] Base do Leonardo: mesma API (`ufModel`, `typeTrip`, `way`, `title`, `interval`) e
/// mesma estrutura (selos no topo sobre a foto + faixa escura embaixo). O que mudou:
/// - Visual alinhado ao design aprovado: tokens do `MallaTheme` (cores, fontes, raio) no lugar
///   dos `TODO: aplicar as cores` / `trocar essa cor`.
/// - CORREÇÃO: `Image(ufModel.assetName)` não existia para Goiás ("goiais"), Rio Grande do Norte e
///   Roraima. Agora `UFPhotoBackground` escolhe a foto certa e, se não houver, usa um degradê.
/// - `heading` (opcional): título do card (cidade de destino). Sem ele, mostra o nome do estado
///   como antes.
/// - Responsivo: altura mínima (`minHeight`) em vez de fixa e selos em `ViewThatFits` — se não
///   couberem lado a lado, empilham.
/// - Removido o `.padding(.horizontal)` externo: a margem passa a ser responsabilidade da lista.
struct CardTripComponent: View {
    let ufModel: UFModel
    let typeTrip: TripType
    let way: WayTypeModel
    let title: UFModel
    let interval: String
    var heading: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            badges
                .padding(10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .background { UFPhotoBackground(uf: ufModel) }
                .clipped()

            VStack(alignment: .leading, spacing: 2) {
                Text(heading ?? title.rawValue)
                    .font(.serif(20))
                    .foregroundStyle(.white)
                    .lineLimit(2)

                Text(interval)
                    .font(.jakarta(13))
                    .foregroundStyle(MallaTheme.sage)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(MallaTheme.primary)
        }
        .frame(maxWidth: .infinity, minHeight: 170)
        .clipShape(RoundedRectangle(cornerRadius: MallaTheme.cardRadius, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(heading ?? title.rawValue), \(interval), \(typeTrip.rawValue), lista de \(way.rawValue.lowercased())")
    }

    /// Selos "motivo" + "ida/volta". Lado a lado quando cabem; empilhados quando não.
    private var badges: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { typeBadge; wayBadge }
            VStack(alignment: .trailing, spacing: 6) { typeBadge; wayBadge }
        }
    }

    private var typeBadge: some View {
        badge(typeTrip.rawValue, foreground: .white, background: MallaTheme.secondary)
    }

    private var wayBadge: some View {
        badge(way.rawValue, foreground: MallaTheme.primary, background: MallaTheme.background)
    }

    private func badge(_ text: String, foreground: Color, background: Color) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(foreground)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(Capsule().fill(background))
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 16) {
            CardTripComponent(ufModel: .ma, typeTrip: .freeTime, way: .goWay, title: .ma,
                              interval: "12–18 dez.", heading: "São Luís")
            CardTripComponent(ufModel: .ac, typeTrip: .work, way: .returnWay, title: .ac,
                              interval: "12–18 dez.")
            CardTripComponent(ufModel: .sp, typeTrip: .freeTime, way: .goWay, title: .sp,
                              interval: "12–18 dez.")
            // Sem foto no catálogo → degradê.
            CardTripComponent(ufModel: .rr, typeTrip: .work, way: .returnWay, title: .rr,
                              interval: "12–18 dez.")
        }
        .padding()
    }
    .background(MallaTheme.background)
}
