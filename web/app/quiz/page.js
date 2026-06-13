"use client";

// Funnel de adquisición: quiz de 8 preguntas → perfil personalizado → checkout.
// Captura UTM de la URL para atribución de campañas de pago.
import { Suspense, useEffect, useMemo, useState } from "react";
import { useSearchParams } from "next/navigation";
import { supabase } from "@/lib/supabase";
import {
  QUIZ_TEXTS,
  QUIZ_QUESTIONS,
  QUIZ_PROFILES,
  computeProfile,
} from "@/lib/quizData";

function QuizContent() {
  const searchParams = useSearchParams();
  const lang = searchParams.get("lang") === "en" ? "en" : "es";

  const texts = QUIZ_TEXTS[lang];
  const questions = QUIZ_QUESTIONS[lang];

  // Fases: quiz → email → result
  const [phase, setPhase] = useState("quiz");
  const [step, setStep] = useState(0);
  const [answers, setAnswers] = useState({});
  const [email, setEmail] = useState("");
  const [checkoutLoading, setCheckoutLoading] = useState(null);
  const [checkoutError, setCheckoutError] = useState(null);

  const utm = useMemo(
    () => ({
      source: searchParams.get("utm_source"),
      campaign: searchParams.get("utm_campaign"),
      medium: searchParams.get("utm_medium"),
    }),
    [searchParams]
  );

  // Persistir UTM para la atribución del checkout
  useEffect(() => {
    if (utm.source) sessionStorage.setItem("camilia_utm", JSON.stringify(utm));
  }, [utm]);

  const profileKey = useMemo(
    () => (phase === "result" ? computeProfile(answers) : null),
    [phase, answers]
  );
  const profile = profileKey ? QUIZ_PROFILES[lang][profileKey] : null;

  function selectAnswer(questionId, optionId) {
    const updated = { ...answers, [questionId]: optionId };
    setAnswers(updated);
    if (step < questions.length - 1) {
      setStep(step + 1);
    } else {
      setPhase("email");
    }
  }

  async function submitLead(withEmail) {
    const finalProfile = computeProfile(answers);
    await supabase.from("web_leads").insert({
      email: withEmail ? email : null,
      quiz_answers: answers,
      profile_type: finalProfile,
      utm_source: utm.source,
      utm_campaign: utm.campaign,
      utm_medium: utm.medium,
      language: lang,
    });
    setPhase("result");
  }

  async function startCheckout(plan) {
    setCheckoutError(null);
    setCheckoutLoading(plan);
    try {
      const storedUtm = JSON.parse(sessionStorage.getItem("camilia_utm") || "{}");
      const response = await fetch(
        `${process.env.NEXT_PUBLIC_SUPABASE_URL}/functions/v1/create-checkout-session`,
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            plan,
            email: email || null,
            language: lang,
            utmSource: storedUtm.source || utm.source,
            utmCampaign: storedUtm.campaign || utm.campaign,
            successUrl: `${window.location.origin}/quiz/success?lang=${lang}`,
            cancelUrl: window.location.href,
          }),
        }
      );
      const json = await response.json();
      if (!response.ok) throw new Error(json.error || "Error");
      window.location.href = json.url;
    } catch (err) {
      setCheckoutError(err.message);
      setCheckoutLoading(null);
    }
  }

  const progress = phase === "quiz" ? (step / questions.length) * 100 : 100;

  return (
    <div className="container quiz-container">
      <div className="brand" style={{ justifyContent: "center" }}>
        <div className="brand-logo">🌱</div>
        <div>
          <h1>Camilia</h1>
        </div>
      </div>

      <div className="quiz-progress">
        <div className="quiz-progress-fill" style={{ width: `${progress}%` }} />
      </div>

      {phase === "quiz" && (
        <div className="card quiz-card">
          {step === 0 && (
            <>
              <h2 style={{ fontSize: 22, marginBottom: 4 }}>{texts.title}</h2>
              <p className="notice" style={{ marginBottom: 18 }}>{texts.subtitle}</p>
            </>
          )}
          <p className="quiz-question">{questions[step].question}</p>
          <div className="quiz-options">
            {questions[step].options.map((option) => (
              <button
                key={option.id}
                className="quiz-option"
                onClick={() => selectAnswer(questions[step].id, option.id)}
              >
                {option.label}
              </button>
            ))}
          </div>
          <p className="notice" style={{ textAlign: "center", marginTop: 14 }}>
            {step + 1} / {questions.length}
          </p>
        </div>
      )}

      {phase === "email" && (
        <div className="card quiz-card">
          <h2 style={{ marginBottom: 14 }}>{texts.emailLabel}</h2>
          <input
            type="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            placeholder={texts.emailPlaceholder}
          />
          <button onClick={() => submitLead(true)} disabled={!email.includes("@")}>
            {texts.seeResult}
          </button>
          <button
            className="secondary"
            style={{ width: "100%", marginTop: 10 }}
            onClick={() => submitLead(false)}
          >
            {texts.emailSkip}
          </button>
        </div>
      )}

      {phase === "result" && profile && (
        <div className="card quiz-card">
          <p className="notice" style={{ textTransform: "uppercase", letterSpacing: "0.08em" }}>
            {texts.resultTitle}
          </p>
          <h2 style={{ fontSize: 26, margin: "6px 0 18px" }}>{profile.name}</h2>

          <ul className="quiz-insights">
            {profile.insights.map((insight) => (
              <li key={insight}>{insight}</li>
            ))}
          </ul>

          <button
            onClick={() => startCheckout("monthly")}
            disabled={checkoutLoading !== null}
          >
            {checkoutLoading === "monthly" ? "..." : texts.resultCta}
          </button>
          <p className="notice" style={{ textAlign: "center", marginTop: 8 }}>
            {texts.resultPricing}
          </p>

          <button
            className="secondary"
            style={{ width: "100%", marginTop: 12 }}
            onClick={() => startCheckout("yearly")}
            disabled={checkoutLoading !== null}
          >
            {checkoutLoading === "yearly" ? "..." : texts.yearlyOption}
          </button>

          {checkoutError && <p className="error" style={{ marginTop: 10 }}>{checkoutError}</p>}

          <p className="privacy-note" style={{ marginTop: 16 }}>{texts.disclaimer}</p>
        </div>
      )}
    </div>
  );
}

export default function QuizPage() {
  return (
    <Suspense>
      <QuizContent />
    </Suspense>
  );
}
