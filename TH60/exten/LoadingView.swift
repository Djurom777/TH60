//
//  LoadingView.swift
//  TH60
//
//  Created by IGOR on 22/09/2025.
//

import SwiftUI

struct LoadingView: View {
    var body: some View {

        ZStack {
            
            Color.white
                .ignoresSafeArea()
            
            VStack {
                
                Image("ai60")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 130)
                
            }
            
            VStack {
                
                Spacer()
                
                ProgressView()
                    .padding()
            }
        }
    }
}

#Preview {
    LoadingView()
}
