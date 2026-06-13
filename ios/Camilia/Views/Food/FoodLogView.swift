import SwiftUI
import SwiftData
import PhotosUI

struct FoodLogView: View {
    @EnvironmentObject var subscriptionService: SubscriptionService
    @ObservedObject private var moduleService = ModuleService.shared
    @ObservedObject private var foodLogService = FoodLogService.shared
    @ObservedObject private var healthService = HealthProfileService.shared
    @StateObject private var claudeService = ClaudeService.shared
    @StateObject private var scannerService = FoodScannerService()
    @Query(sort: \LocalFoodLog.loggedAt, order: .reverse) private var foodLogs: [LocalFoodLog]
    @Environment(\.modelContext) private var modelContext

    @State private var showBarcodeScanner = false
    @State private var showManualEntry = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var selectedShelfPhoto: PhotosPickerItem?
    @State private var analysisResult: FoodAnalysis?
    @State private var shelfResult: ShelfAnalysis?
    @State private var isAnalyzing = false
    @State private var showUpgrade = false
    @State private var manualName = ""
    @State private var manualSugar = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if moduleService.focusAreas.contains(.fitness) {
                        gymNutritionTip
                    }
                    healthContextBanner
                    scanOptions
                    if let analysis = analysisResult {
                        analysisCard(analysis)
                    }
                    if let shelf = shelfResult {
                        shelfRankingCard(shelf)
                    }
                    recentLogs
                }
                .padding(AppTheme.padding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Nutrición")
            .sheet(isPresented: $showBarcodeScanner) {
                BarcodeScannerView { barcode in
                    showBarcodeScanner = false
                    analyzeBarcode(barcode)
                }
            }
            .sheet(isPresented: $showManualEntry) {
                manualEntrySheet
            }
            .sheet(isPresented: $showUpgrade) { PremiumView() }
            .onChange(of: selectedPhoto) { _, item in
                Task { await processPhoto(item) }
            }
            .onChange(of: selectedShelfPhoto) { _, item in
                Task { await processShelfPhoto(item) }
            }
            .task {
                await foodLogService.loadLogs()
                await healthService.loadProfile()
            }
        }
    }

    @ViewBuilder
    private var healthContextBanner: some View {
        if let health = healthService.healthProfile, !health.activeConditions.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Tu perfil de salud")
                    .font(.subheadline.bold())
                TagWrapView(tags: health.activeConditions.map(\.title))
                Text("El análisis se adapta a tus necesidades. No sustituye consejo médico.")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
    }

    private var gymNutritionTip: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Nutrición post-entreno", systemImage: "dumbbell.fill")
                .font(.subheadline.bold())
                .foregroundStyle(WellnessModule.fitness.color)
            Text("Post-entreno: prioriza proteína (20-30g) y carbohidratos de calidad. Escanea tu batido o comida para revisar azúcar oculta.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var scanOptions: some View {
        VStack(spacing: 12) {
            Text("Registro nutricional")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text("Azúcar oculta, etiquetas y platos. Parte del módulo Nutrición de Camilia.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button { showBarcodeScanner = true } label: {
                scanButton("Escanear código de barras", icon: "barcode.viewfinder")
            }

            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                scanButton("Foto de etiqueta o plato", icon: "camera.fill")
            }

            PhotosPicker(selection: $selectedShelfPhoto, matching: .images) {
                scanButton("Foto a la estantería (compara opciones)", icon: "rectangle.split.3x1.fill")
            }

            Button { showManualEntry = true } label: {
                scanButton("Entrada manual", icon: "pencil")
            }
        }
    }

    private func scanButton(_ title: String, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(AppTheme.primary)
                .frame(width: 40)
            Text(title)
                .foregroundStyle(AppTheme.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(AppTheme.textSecondary)
        }
        .padding()
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func analysisCard(_ analysis: FoodAnalysis) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(analysis.name)
                .font(.headline)

            if let grams = analysis.sugarGrams {
                HStack {
                    Text("\(String(format: "%.1f", grams))g azúcar")
                        .font(.title2.bold())
                        .foregroundStyle(grams > 10 ? AppTheme.sosRed : AppTheme.primary)
                    if let tsp = analysis.teaspoonsEquivalent {
                        Text("≈ \(String(format: "%.1f", tsp)) cucharaditas")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }

            if let hidden = analysis.hiddenSugars, !hidden.isEmpty {
                Text("Azúcar oculta: \(hidden.joined(separator: ", "))")
                    .font(.caption)
                    .foregroundStyle(AppTheme.accent)
            }

            healthMetricChips(analysis)

            if let text = analysis.analysis {
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            if let swap = analysis.swapSuggestion {
                Label(swap, systemImage: "arrow.triangle.swap")
                    .font(.caption)
                    .foregroundStyle(AppTheme.primary)
            }

            // Alternativa con enlace de afiliado si coincide con el producto o el swap
            if let affiliate = AffiliateService.shared.match(for: "\(analysis.name) \(analysis.swapSuggestion ?? "")") {
                AffiliateLinkButton(product: affiliate)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .task { await AffiliateService.shared.loadIfNeeded() }
    }

    @ViewBuilder
    private func healthMetricChips(_ analysis: FoodAnalysis) -> some View {
        let health = healthService.healthProfile
        HStack(spacing: 8) {
            if health?.needsLowGI == true || health?.hasGlucoseCondition == true {
                if let carbs = analysis.carbsGrams {
                    metricChip("\(String(format: "%.0f", carbs))g carbs", color: WellnessModule.glucose.color)
                }
                if let gi = analysis.glycemicNote {
                    metricChip("IG \(giLabel(gi))", color: giColor(gi))
                }
            }
            if health?.needsLowSodium == true, let sodium = analysis.sodiumMg {
                metricChip("\(String(format: "%.0f", sodium))mg sodio", color: .orange)
            }
            if health?.needsGlutenFree == true, let flags = analysis.allergenFlags, !flags.isEmpty {
                let hasGluten = flags.contains { $0.lowercased().contains("gluten") }
                metricChip(
                    hasGluten ? "Contiene gluten" : "Sin gluten aparente",
                    color: hasGluten ? AppTheme.sosRed : AppTheme.primary
                )
            }
        }
    }

    private func metricChip(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.caption.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }

    private func giLabel(_ note: String) -> String {
        switch note {
        case "low": return "bajo"
        case "medium": return "medio"
        case "high": return "alto"
        default: return note
        }
    }

    private func giColor(_ note: String) -> Color {
        switch note {
        case "low": return AppTheme.primary
        case "medium": return AppTheme.accent
        case "high": return AppTheme.sosRed
        default: return AppTheme.textSecondary
        }
    }

    private struct DisplayFoodLog: Identifiable {
        let id: UUID
        let name: String
        let sugarGrams: Double
        let glycemicNote: String?
        let scanType: String
    }

    private var mergedLogs: [DisplayFoodLog] {
        var seen = Set<UUID>()
        var result: [DisplayFoodLog] = []
        for remote in foodLogService.remoteLogs {
            result.append(DisplayFoodLog(
                id: remote.id,
                name: remote.name,
                sugarGrams: remote.sugarGrams ?? 0,
                glycemicNote: remote.glycemicNote,
                scanType: remote.scanType ?? "cloud"
            ))
            seen.insert(remote.id)
        }
        for local in foodLogs where !seen.contains(local.id) {
            result.append(DisplayFoodLog(
                id: local.id,
                name: local.name,
                sugarGrams: local.sugarGrams,
                glycemicNote: nil,
                scanType: local.scanType
            ))
        }
        return result.sorted { $0.name < $1.name }
    }

    private var recentLogs: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Registros recientes")
                .font(.headline)

            let displayLogs = mergedLogs
            if displayLogs.isEmpty {
                Text("Aún no has registrado alimentos")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                ForEach(displayLogs, id: \.id) { log in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(log.name)
                                .font(.subheadline.bold())
                            Text(log.scanType)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(String(format: "%.0f", log.sugarGrams))g azúcar")
                                .font(.headline)
                                .foregroundStyle(log.sugarGrams > 10 ? AppTheme.sosRed : AppTheme.primary)
                            if let gi = log.glycemicNote {
                                Text("IG \(giLabel(gi))")
                                    .font(.caption2)
                                    .foregroundStyle(giColor(gi))
                            }
                        }
                    }
                    .padding()
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }

    private var manualEntrySheet: some View {
        NavigationStack {
            Form {
                TextField("Nombre del alimento", text: $manualName)
                TextField("Azúcar (gramos)", text: $manualSugar)
                    .keyboardType(.decimalPad)
            }
            .navigationTitle("Entrada manual")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { showManualEntry = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        let grams = Double(manualSugar) ?? 0
                        let log = LocalFoodLog(name: manualName, sugarGrams: grams, scanType: "manual")
                        modelContext.insert(log)
                        Task {
                            await foodLogService.saveLog(name: manualName, sugarGrams: grams, scanType: "manual")
                        }
                        showManualEntry = false
                    }
                }
            }
        }
    }

    private func analyzeBarcode(_ barcode: String) {
        isAnalyzing = true
        Task {
            do {
                analysisResult = try await claudeService.analyzeFood(barcode: barcode, scanType: "barcode")
                if let result = analysisResult {
                    await persistAnalysis(result, scanType: "barcode")
                }
            } catch let error as ClaudeError {
                if case .premiumRequired = error { showUpgrade = true }
            } catch {}
            isAnalyzing = false
        }
    }

    private func processPhoto(_ item: PhotosPickerItem?) async {
        guard let item,
              let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }

        if !subscriptionService.isPremium {
            showUpgrade = true
            return
        }

        isAnalyzing = true
        let ocrText = await scannerService.extractTextFromImage(image)
        let base64 = scannerService.imageToBase64(image)

        do {
            analysisResult = try await claudeService.analyzeFood(
                text: ocrText,
                imageBase64: base64,
                scanType: ocrText != nil ? "label_ocr" : "plate_photo"
            )
            if let result = analysisResult {
                await persistAnalysis(result, scanType: ocrText != nil ? "label_ocr" : "plate_photo")
            }
        } catch {
            if let error = error as? ClaudeError, case .premiumRequired = error {
                showUpgrade = true
            }
        }
        isAnalyzing = false
    }

    private func processShelfPhoto(_ item: PhotosPickerItem?) async {
        guard let item,
              let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }

        if !subscriptionService.isPremium {
            showUpgrade = true
            return
        }

        guard let base64 = scannerService.imageToBase64(image) else { return }

        isAnalyzing = true
        shelfResult = nil
        do {
            shelfResult = try await claudeService.analyzeShelf(imageBase64: base64)
        } catch {
            if let error = error as? ClaudeError, case .premiumRequired = error {
                showUpgrade = true
            }
        }
        isAnalyzing = false
    }

    private func shelfRankingCard(_ shelf: ShelfAnalysis) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Tu mejor opción de la estantería", systemImage: "rectangle.split.3x1.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.primary)
                Spacer()
                Button {
                    shelfResult = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            if let summary = shelf.summary {
                Text(summary)
                    .font(.subheadline)
            }

            ForEach(shelf.products.sorted { $0.rank < $1.rank }) { product in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: shelfRatingIcon(product.rating))
                        .foregroundStyle(shelfRatingColor(product.rating))
                        .padding(.top, 2)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text("\(product.rank). \(product.name)")
                                .font(.subheadline.bold())
                            if product.name == shelf.bestPick {
                                Text("MEJOR PARA TI")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(AppTheme.primary.opacity(0.12))
                                    .foregroundStyle(AppTheme.primary)
                                    .clipShape(Capsule())
                            }
                        }
                        if let why = product.why {
                            Text(why)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        if let flags = product.flags, !flags.isEmpty {
                            Text(flags.joined(separator: " · "))
                                .font(.caption2)
                                .foregroundStyle(AppTheme.sosRed)
                        }
                    }
                    Spacer()
                    if let sugar = product.sugarGramsPer100 {
                        Text("\(String(format: "%.0f", sugar))g/100")
                            .font(.caption.bold())
                            .foregroundStyle(sugar > 10 ? AppTheme.sosRed : AppTheme.primary)
                    }
                }
                .padding(.vertical, 4)
            }

            Text("Ranking según tu perfil de bienestar. No es consejo médico.")
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func shelfRatingIcon(_ rating: String?) -> String {
        switch rating {
        case "best": return "star.circle.fill"
        case "avoid": return "xmark.circle.fill"
        default: return "checkmark.circle"
        }
    }

    private func shelfRatingColor(_ rating: String?) -> Color {
        switch rating {
        case "best": return AppTheme.primary
        case "avoid": return AppTheme.sosRed
        default: return AppTheme.textSecondary
        }
    }

    private func persistAnalysis(_ result: FoodAnalysis, scanType: String) async {
        let grams = result.sugarGrams ?? 0
        let log = LocalFoodLog(name: result.name, sugarGrams: grams, scanType: scanType)
        modelContext.insert(log)
        await foodLogService.saveLog(
            name: result.name,
            sugarGrams: grams,
            scanType: scanType,
            analysis: result.analysis,
            carbsGrams: result.carbsGrams,
            fiberGrams: result.fiberGrams,
            sodiumMg: result.sodiumMg,
            glycemicNote: result.glycemicNote,
            allergenFlags: result.allergenFlags
        )
    }
}

private struct TagWrapView: View {
    let tags: [String]

    var body: some View {
        FlowLayoutCompat(spacing: 8) {
            ForEach(tags, id: \.self) { tag in
                Text(tag)
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppTheme.primary.opacity(0.12))
                    .foregroundStyle(AppTheme.primary)
                    .clipShape(Capsule())
            }
        }
    }
}

private struct FlowLayoutCompat<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content

    init(spacing: CGFloat = 8, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: spacing)], alignment: .leading, spacing: spacing) {
            content()
        }
    }
}
