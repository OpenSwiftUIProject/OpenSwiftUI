//
//  FillShapeStyleExample.swift
//  Shared

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

struct FillShapeStyleExample: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            RoundedRectangle(cornerRadius: 8)
                .fill(.fill)
                .frame(height: 24)
            RoundedRectangle(cornerRadius: 8)
                .fill(.fill.secondary)
                .frame(height: 24)
            RoundedRectangle(cornerRadius: 8)
                .fill(.fill.tertiary)
                .frame(height: 24)
            RoundedRectangle(cornerRadius: 8)
                .fill(.fill.quaternary)
                .frame(height: 24)
            RoundedRectangle(cornerRadius: 8)
                .fill(.fill.quinary)
                .frame(height: 24)
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(.primary)
                RoundedRectangle(cornerRadius: 6)
                    .fill(.secondary)
                RoundedRectangle(cornerRadius: 6)
                    .fill(.tertiary)
                RoundedRectangle(cornerRadius: 6)
                    .fill(.quaternary)
                RoundedRectangle(cornerRadius: 6)
                    .fill(.quinary)
            }
            .frame(height: 24)
            .foregroundStyle(.fill)
            Text("Fill Shape Style")
                .foregroundStyle(.fill)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }
}

struct FillShapeStyleMaterialExample: View {
    var body: some View {
        ZStack {
            Color.teal
            VStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(.fill)
                    .frame(height: 24)
                RoundedRectangle(cornerRadius: 8)
                    .fill(.fill.secondary)
                    .frame(height: 24)
                RoundedRectangle(cornerRadius: 8)
                    .fill(.fill.tertiary)
                    .frame(height: 24)
            }
            .padding(16)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            .padding(16)
        }
    }
}

#Preview("FillShapeStyleExample") {
    FillShapeStyleExample()
        .frame(width: 240, height: 260)
}

#Preview("FillShapeStyleMaterialExample") {
    FillShapeStyleMaterialExample()
        .frame(width: 240, height: 180)
}
