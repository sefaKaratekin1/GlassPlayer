import SwiftUI

struct LiquidBackgroundView: View {
    @State private var animateBlobs: Bool = false
    
    var body: some View {
        ZStack {
            // Arka plan derin koyu baz
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.08, blue: 0.14),
                    Color(red: 0.02, green: 0.03, blue: 0.07)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            // Sıvı / Işıltılı Küreler (Liquid Glass yansımaları için)
            GeometryReader { proxy in
                let width = proxy.size.width
                let height = proxy.size.height
                
                ZStack {
                    // 1. Mor / Pembe Küre
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.purple.opacity(0.65), Color.indigo.opacity(0.3), Color.clear],
                                center: .center,
                                startRadius: 20,
                                endRadius: 220
                            )
                        )
                        .frame(width: 380, height: 380)
                        .blur(radius: 50)
                        .offset(
                            x: animateBlobs ? width * 0.25 : -width * 0.2,
                            y: animateBlobs ? -height * 0.2 : -height * 0.05
                        )
                    
                    // 2. Turkuaz / Cam Göbeği Küre
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.cyan.opacity(0.7), Color.blue.opacity(0.3), Color.clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 200
                            )
                        )
                        .frame(width: 340, height: 340)
                        .blur(radius: 45)
                        .offset(
                            x: animateBlobs ? -width * 0.2 : width * 0.25,
                            y: animateBlobs ? height * 0.25 : height * 0.05
                        )
                    
                    // 3. Sıcak Pembe / Turuncu Vurgu
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.pink.opacity(0.55), Color.orange.opacity(0.2), Color.clear],
                                center: .center,
                                startRadius: 20,
                                endRadius: 180
                            )
                        )
                        .frame(width: 300, height: 300)
                        .blur(radius: 55)
                        .offset(
                            x: animateBlobs ? width * 0.1 : -width * 0.15,
                            y: animateBlobs ? height * 0.05 : -height * 0.25
                        )
                }
                .onAppear {
                    withAnimation(
                        Animation.easeInOut(duration: 9.0)
                            .repeatForever(autoreverses: true)
                    ) {
                        animateBlobs.toggle()
                    }
                }
            }
            .ignoresSafeArea()
        }
    }
}
