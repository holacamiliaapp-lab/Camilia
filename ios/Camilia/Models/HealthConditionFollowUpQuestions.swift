import Foundation

enum HealthConditionFollowUpQuestions {
    struct FollowUpQuestion: Identifiable {
        let id: String
        let condition: HealthCondition
        let question: String
        let options: [String]
        let detailKey: String
    }

    static func questions(for conditions: Set<HealthCondition>) -> [FollowUpQuestion] {
        var result: [FollowUpQuestion] = []
        for condition in HealthCondition.allCases where conditions.contains(condition) {
            result.append(contentsOf: questions(for: condition))
        }
        return result
    }

    private static func questions(for condition: HealthCondition) -> [FollowUpQuestion] {
        switch condition {
        case .diabetesT1, .diabetesT2, .prediabetes:
            return [
                FollowUpQuestion(
                    id: "\(condition.rawValue)_diagnostico",
                    condition: condition,
                    question: "¿Te han confirmado glucosa alta o diabetes?",
                    options: ["Sí, diagnosticado", "En seguimiento", "Sospecha sin confirmar", "Prefiero no decir"],
                    detailKey: "diagnostico"
                ),
                FollowUpQuestion(
                    id: "\(condition.rawValue)_monitoreo",
                    condition: condition,
                    question: "¿Cómo monitoreas tu glucosa?",
                    options: ["Sensor continuo (CGM)", "Tiras reactivas", "Análisis médicos periódicos", "No lo monitoreo aún"],
                    detailKey: "monitoreo_glucosa"
                )
            ]
        case .hypertension:
            return [
                FollowUpQuestion(
                    id: "hypertension_medicacion",
                    condition: condition,
                    question: "¿Tomas medicación para la presión?",
                    options: ["Sí, regularmente", "A veces", "No", "Prefiero no decir"],
                    detailKey: "medicacion_hta"
                ),
                FollowUpQuestion(
                    id: "hypertension_sodio",
                    condition: condition,
                    question: "¿Te han recomendado limitar el sodio?",
                    options: ["Sí, estrictamente", "Moderadamente", "No me han dicho", "No lo sé"],
                    detailKey: "sodio_meta"
                )
            ]
        case .celiac:
            return [
                FollowUpQuestion(
                    id: "celiac_estricto",
                    condition: condition,
                    question: "¿Evitas el gluten estrictamente?",
                    options: ["Sí, siempre", "Casi siempre", "A veces", "Estoy aprendiendo"],
                    detailKey: "gluten_estricto"
                )
            ]
        case .pcos:
            return [
                FollowUpQuestion(
                    id: "pcos_foco",
                    condition: condition,
                    question: "¿En qué te gustaría enfocarte con el SOP?",
                    options: ["Energía y antojos", "Peso", "Ciclo hormonal", "Todo lo anterior"],
                    detailKey: "pcos_foco"
                )
            ]
        }
    }

    static func hasGlucoseMonitoringAnswer(in details: [String: String]) -> Bool {
        details["monitoreo_glucosa"] != nil
    }
}
