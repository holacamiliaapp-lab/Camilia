// Preguntas del quiz de adquisición (portadas del onboarding fingerprint)
// con textos en español e inglés.

export const QUIZ_TEXTS = {
  es: {
    title: "¿Qué tipo de relación tienes con el azúcar?",
    subtitle: "2 minutos · descubre tu perfil y tu plan personalizado",
    next: "Siguiente",
    seeResult: "Ver mi perfil",
    emailLabel: "Tu email (para guardarte el resultado)",
    emailPlaceholder: "tu@email.com",
    emailSkip: "Continuar sin email",
    resultTitle: "Tu perfil",
    resultCta: "Empezar mi plan personalizado",
    resultPricing: "7 días gratis · luego 12,99€/mes · cancela cuando quieras",
    yearlyOption: "O ahorra con el plan anual: 109,99€/año",
    disclaimer: "Camilia es una app de bienestar. No sustituye consejo médico profesional.",
  },
  en: {
    title: "What's your relationship with sugar?",
    subtitle: "2 minutes · discover your profile and personalized plan",
    next: "Next",
    seeResult: "See my profile",
    emailLabel: "Your email (to save your result)",
    emailPlaceholder: "you@email.com",
    emailSkip: "Continue without email",
    resultTitle: "Your profile",
    resultCta: "Start my personalized plan",
    resultPricing: "7 days free · then €12.99/month · cancel anytime",
    yearlyOption: "Or save with the yearly plan: €109.99/year",
    disclaimer: "Camilia is a wellness app. It does not replace professional medical advice.",
  },
};

export const QUIZ_QUESTIONS = {
  es: [
    {
      id: "sweet_type",
      question: "¿Qué te pierde más?",
      options: [
        { id: "chocolate", label: "Chocolate y dulces" },
        { id: "pastries", label: "Bollería y galletas" },
        { id: "drinks", label: "Refrescos y bebidas dulces" },
        { id: "snacking", label: "Picoteo constante" },
      ],
    },
    {
      id: "critical_time",
      question: "¿Cuándo pega más fuerte el antojo?",
      options: [
        { id: "morning", label: "Por la mañana" },
        { id: "after_lunch", label: "Después de comer" },
        { id: "afternoon", label: "Media tarde (17-19h)" },
        { id: "night", label: "Por la noche" },
      ],
    },
    {
      id: "trigger",
      question: "¿Qué suele disparar el antojo?",
      options: [
        { id: "stress", label: "Estrés o ansiedad" },
        { id: "boredom", label: "Aburrimiento" },
        { id: "tiredness", label: "Cansancio" },
        { id: "social", label: "Situaciones sociales" },
      ],
    },
    {
      id: "attempts",
      question: "¿Cuántas veces has intentado dejarlo?",
      options: [
        { id: "first", label: "Esta es la primera" },
        { id: "few", label: "2 o 3 veces" },
        { id: "many", label: "He perdido la cuenta" },
      ],
    },
    {
      id: "relapse_pattern",
      question: "Cuando fallas un día, ¿qué pasa?",
      options: [
        { id: "guilt", label: "Me siento culpable" },
        { id: "abandon", label: "Lo abandono todo" },
        { id: "continue", label: "Sigo como si nada" },
        { id: "unaware", label: "Ni me doy cuenta de que fallé" },
      ],
    },
    {
      id: "energy",
      question: "¿Cómo es tu energía durante el día?",
      options: [
        { id: "stable", label: "Bastante estable" },
        { id: "crashes", label: "Con bajones después de comer" },
        { id: "rollercoaster", label: "Una montaña rusa" },
      ],
    },
    {
      id: "control",
      question: "Cuando llega el antojo, ¿quién decide?",
      options: [
        { id: "me", label: "Yo, casi siempre" },
        { id: "depends", label: "Depende del día" },
        { id: "craving", label: "El antojo, casi siempre" },
      ],
    },
    {
      id: "goal",
      question: "¿Qué quieres conseguir?",
      options: [
        { id: "energy", label: "Más energía estable" },
        { id: "weight", label: "Cuidar mi peso" },
        { id: "health", label: "Mejorar mi salud" },
        { id: "control", label: "Recuperar el control" },
      ],
    },
  ],
  en: [
    {
      id: "sweet_type",
      question: "What's your biggest weakness?",
      options: [
        { id: "chocolate", label: "Chocolate and sweets" },
        { id: "pastries", label: "Pastries and cookies" },
        { id: "drinks", label: "Sodas and sweet drinks" },
        { id: "snacking", label: "Constant snacking" },
      ],
    },
    {
      id: "critical_time",
      question: "When do cravings hit hardest?",
      options: [
        { id: "morning", label: "In the morning" },
        { id: "after_lunch", label: "After lunch" },
        { id: "afternoon", label: "Mid-afternoon (5-7pm)" },
        { id: "night", label: "At night" },
      ],
    },
    {
      id: "trigger",
      question: "What usually triggers the craving?",
      options: [
        { id: "stress", label: "Stress or anxiety" },
        { id: "boredom", label: "Boredom" },
        { id: "tiredness", label: "Tiredness" },
        { id: "social", label: "Social situations" },
      ],
    },
    {
      id: "attempts",
      question: "How many times have you tried to quit?",
      options: [
        { id: "first", label: "This is my first" },
        { id: "few", label: "2 or 3 times" },
        { id: "many", label: "I've lost count" },
      ],
    },
    {
      id: "relapse_pattern",
      question: "When you slip up, what happens?",
      options: [
        { id: "guilt", label: "I feel guilty" },
        { id: "abandon", label: "I give up entirely" },
        { id: "continue", label: "I keep going" },
        { id: "unaware", label: "I don't even notice" },
      ],
    },
    {
      id: "energy",
      question: "How's your energy during the day?",
      options: [
        { id: "stable", label: "Fairly stable" },
        { id: "crashes", label: "Crashes after meals" },
        { id: "rollercoaster", label: "A rollercoaster" },
      ],
    },
    {
      id: "control",
      question: "When the craving comes, who decides?",
      options: [
        { id: "me", label: "Me, almost always" },
        { id: "depends", label: "Depends on the day" },
        { id: "craving", label: "The craving, almost always" },
      ],
    },
    {
      id: "goal",
      question: "What do you want to achieve?",
      options: [
        { id: "energy", label: "More stable energy" },
        { id: "weight", label: "Manage my weight" },
        { id: "health", label: "Improve my health" },
        { id: "control", label: "Take back control" },
      ],
    },
  ],
};

// Perfiles resultado con insights personalizados por respuesta
export const QUIZ_PROFILES = {
  es: {
    emotional: {
      name: "Comedor emocional",
      insights: [
        "Tu antojo no es hambre: es tu sistema nervioso pidiendo alivio rápido.",
        "Atacar el estrés (no el azúcar) es lo que hace que esta vez funcione.",
        "Las personas con tu perfil mejoran más con técnicas de regulación + plan flexible.",
      ],
    },
    habit: {
      name: "Picoteador por hábito",
      insights: [
        "Tu azúcar funciona en piloto automático: lugares y horas concretas lo disparan.",
        "Los micro-cambios de entorno funcionan mejor que la fuerza de voluntad.",
        "Con tu perfil, romper la cadena del hábito 2 semanas suele ser el punto de inflexión.",
      ],
    },
    energy: {
      name: "Buscador de energía",
      insights: [
        "Usas el azúcar como combustible: los bajones de glucosa te empujan al siguiente dulce.",
        "Estabilizar tus comidas (proteína + fibra) corta el ciclo desde la raíz.",
        "Tu perfil responde muy rápido: la energía estable se nota en 7-10 días.",
      ],
    },
    social: {
      name: "Dulce social",
      insights: [
        "Tu azúcar vive en planes, celebraciones y compromisos: decir que no te cuesta.",
        "Tener un plan preparado antes de cada situación social lo cambia todo.",
        "Con tu perfil, los guiones de situación son la herramienta más eficaz.",
      ],
    },
  },
  en: {
    emotional: {
      name: "Emotional eater",
      insights: [
        "Your craving isn't hunger: it's your nervous system asking for quick relief.",
        "Tackling stress (not sugar) is what makes it work this time.",
        "People with your profile improve most with regulation techniques + a flexible plan.",
      ],
    },
    habit: {
      name: "Habit snacker",
      insights: [
        "Your sugar runs on autopilot: specific places and times trigger it.",
        "Small environment changes work better than willpower.",
        "With your profile, breaking the habit chain for 2 weeks is usually the turning point.",
      ],
    },
    energy: {
      name: "Energy chaser",
      insights: [
        "You use sugar as fuel: glucose crashes push you to the next sweet.",
        "Stabilizing your meals (protein + fiber) cuts the cycle at the root.",
        "Your profile responds fast: stable energy shows up in 7-10 days.",
      ],
    },
    social: {
      name: "Social sweet tooth",
      insights: [
        "Your sugar lives in plans, celebrations and commitments: saying no is hard.",
        "Having a plan ready before each social situation changes everything.",
        "With your profile, situation playbooks are the most effective tool.",
      ],
    },
  },
};

// Determina el perfil dominante a partir de las respuestas
export function computeProfile(answers) {
  const scores = { emotional: 0, habit: 0, energy: 0, social: 0 };

  if (answers.trigger === "stress") scores.emotional += 2;
  if (answers.trigger === "boredom") scores.habit += 2;
  if (answers.trigger === "tiredness") scores.energy += 2;
  if (answers.trigger === "social") scores.social += 2;

  if (answers.relapse_pattern === "guilt" || answers.relapse_pattern === "abandon") {
    scores.emotional += 1;
  }
  if (answers.relapse_pattern === "unaware") scores.habit += 1;

  if (answers.energy === "crashes" || answers.energy === "rollercoaster") {
    scores.energy += 1;
  }
  if (answers.sweet_type === "snacking") scores.habit += 1;
  if (answers.sweet_type === "drinks") scores.energy += 1;
  if (answers.goal === "energy") scores.energy += 1;
  if (answers.goal === "control") scores.emotional += 1;

  return Object.entries(scores).sort((a, b) => b[1] - a[1])[0][0];
}
