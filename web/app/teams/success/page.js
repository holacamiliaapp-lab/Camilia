"use client";

// Éxito del checkout B2B: la organización ya está creada por el webhook.
// El responsable accede al panel con un magic link a su email.
import { useState } from "react";
import { supabase } from "@/lib/supabase";

export default function TeamsSuccessPage() {
  const [email, setEmail] = useState("");
  const [status, setStatus] = useState(null);

  async function sendMagicLink(event) {
    event.preventDefault();
    setStatus(null);
    const { error } = await supabase.auth.signInWithOtp({
      email,
      options: { emailRedirectTo: `${window.location.origin}/dashboard` },
    });
    setStatus(error ? error.message : "sent");
  }

  return (
    <div className="container quiz-container">
      <div className="brand" style={{ justifyContent: "center" }}>
        <div className="brand-logo">🌱</div>
        <div>
          <h1>Camilia for Teams</h1>
        </div>
      </div>

      <div className="card quiz-card" style={{ textAlign: "center" }}>
        <div style={{ fontSize: 48, marginBottom: 8 }}>🎉</div>
        <h2 style={{ fontSize: 24, marginBottom: 4 }}>¡Equipo activado!</h2>
        <p className="notice" style={{ marginBottom: 18 }}>
          Tu organización y los códigos de activación ya están creados.
        </p>

        <ol style={{ textAlign: "left", paddingLeft: 22, lineHeight: 2 }}>
          <li>Accede al panel con el email del responsable que usaste al pagar</li>
          <li>Copia los códigos de activación desde el panel</li>
          <li>Repártelos a tu equipo: cada persona los canjea en la app</li>
        </ol>
      </div>

      <div className="card quiz-card">
        <h2 style={{ fontSize: 17, marginBottom: 4 }}>Acceder al panel</h2>
        <p className="notice" style={{ marginBottom: 12 }}>
          Te enviamos un enlace de acceso directo (sin contraseña)
        </p>
        <form onSubmit={sendMagicLink}>
          <input
            type="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            placeholder="rrhh@empresa.com"
            required
          />
          <button type="submit">Enviar enlace de acceso</button>
        </form>
        {status === "sent" && (
          <p className="success" style={{ marginTop: 10 }}>
            Enlace enviado. Revisa tu correo (y el spam).
          </p>
        )}
        {status && status !== "sent" && (
          <p className="error" style={{ marginTop: 10 }}>{status}</p>
        )}
      </div>
    </div>
  );
}
