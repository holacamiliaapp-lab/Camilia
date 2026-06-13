"use client";

// Confirmación tras el pago en Stripe: instrucciones de descarga
// y magic link (OTP de Supabase) para entrar en la app con su email.
import { Suspense, useState } from "react";
import { useSearchParams } from "next/navigation";
import { supabase } from "@/lib/supabase";

const TEXTS = {
  es: {
    title: "¡Pago completado!",
    subtitle: "Tu plan premium ya está activo",
    step1: "Descarga Camilia en el App Store",
    step2: "Entra con el mismo email que usaste al pagar",
    step3: "Tu premium se activará automáticamente",
    magicTitle: "¿Prefieres un enlace directo?",
    magicLabel: "Te enviamos un enlace de acceso a tu email",
    emailPlaceholder: "tu@email.com",
    send: "Enviar enlace",
    sent: "Enlace enviado. Revisa tu correo (y el spam).",
    download: "Descargar en el App Store",
  },
  en: {
    title: "Payment complete!",
    subtitle: "Your premium plan is now active",
    step1: "Download Camilia on the App Store",
    step2: "Sign in with the same email you used to pay",
    step3: "Your premium will activate automatically",
    magicTitle: "Prefer a direct link?",
    magicLabel: "We'll send a sign-in link to your email",
    emailPlaceholder: "you@email.com",
    send: "Send link",
    sent: "Link sent. Check your inbox (and spam).",
    download: "Download on the App Store",
  },
};

function SuccessContent() {
  const searchParams = useSearchParams();
  const lang = searchParams.get("lang") === "en" ? "en" : "es";
  const t = TEXTS[lang];

  const [email, setEmail] = useState("");
  const [status, setStatus] = useState(null);

  async function sendMagicLink(event) {
    event.preventDefault();
    setStatus(null);
    const { error } = await supabase.auth.signInWithOtp({ email });
    setStatus(error ? error.message : "sent");
  }

  return (
    <div className="container quiz-container">
      <div className="brand" style={{ justifyContent: "center" }}>
        <div className="brand-logo">🌱</div>
        <div>
          <h1>Camilia</h1>
        </div>
      </div>

      <div className="card quiz-card" style={{ textAlign: "center" }}>
        <div style={{ fontSize: 48, marginBottom: 8 }}>🎉</div>
        <h2 style={{ fontSize: 24, marginBottom: 4 }}>{t.title}</h2>
        <p className="notice" style={{ marginBottom: 22 }}>{t.subtitle}</p>

        <ol style={{ textAlign: "left", paddingLeft: 22, marginBottom: 22, lineHeight: 2 }}>
          <li>{t.step1}</li>
          <li>{t.step2}</li>
          <li>{t.step3}</li>
        </ol>

        <a
          href="https://apps.apple.com/app/camilia"
          target="_blank"
          rel="noopener noreferrer"
          style={{ display: "block" }}
        >
          <button style={{ width: "100%" }}>{t.download}</button>
        </a>
      </div>

      <div className="card quiz-card">
        <h2 style={{ fontSize: 17, marginBottom: 4 }}>{t.magicTitle}</h2>
        <p className="notice" style={{ marginBottom: 12 }}>{t.magicLabel}</p>
        <form onSubmit={sendMagicLink}>
          <input
            type="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            placeholder={t.emailPlaceholder}
            required
          />
          <button type="submit">{t.send}</button>
        </form>
        {status === "sent" && <p className="success" style={{ marginTop: 10 }}>{t.sent}</p>}
        {status && status !== "sent" && <p className="error" style={{ marginTop: 10 }}>{status}</p>}
      </div>
    </div>
  );
}

export default function SuccessPage() {
  return (
    <Suspense>
      <SuccessContent />
    </Suspense>
  );
}
