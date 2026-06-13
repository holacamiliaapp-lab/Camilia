"use client";

// Camilia for Teams (self-serve): pricing por plaza + Stripe Checkout.
// El webhook crea la organización y los códigos automáticamente.
import { useState } from "react";

const PRICE_PER_SEAT = 6.99;

export default function TeamsPage() {
  const [orgName, setOrgName] = useState("");
  const [adminEmail, setAdminEmail] = useState("");
  const [seats, setSeats] = useState(10);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);

  const monthlyTotal = (seats * PRICE_PER_SEAT).toFixed(2);

  async function startCheckout(event) {
    event.preventDefault();
    setError(null);
    setLoading(true);
    try {
      const response = await fetch(
        `${process.env.NEXT_PUBLIC_SUPABASE_URL}/functions/v1/create-checkout-session`,
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            plan: "teams",
            orgName,
            adminEmail,
            seats,
            successUrl: `${window.location.origin}/teams/success`,
            cancelUrl: window.location.href,
          }),
        }
      );
      const json = await response.json();
      if (!response.ok) throw new Error(json.error || "Error del servidor");
      window.location.href = json.url;
    } catch (err) {
      setError(err.message);
      setLoading(false);
    }
  }

  return (
    <div className="container quiz-container">
      <div className="brand" style={{ justifyContent: "center" }}>
        <div className="brand-logo">🌱</div>
        <div>
          <h1>Camilia for Teams</h1>
          <span>Bienestar para tu equipo</span>
        </div>
      </div>

      <div className="card quiz-card">
        <h2 style={{ fontSize: 22, marginBottom: 6 }}>
          Menos azúcar, más energía en tu empresa
        </h2>
        <p className="notice" style={{ marginBottom: 18 }}>
          Cada plaza incluye acceso premium completo: coach IA, modo SOS,
          módulos de bienestar y métricas anónimas agregadas para RRHH.
        </p>

        <ul className="quiz-insights" style={{ marginBottom: 18 }}>
          <li>Acceso premium de 12 meses por empleado</li>
          <li>Panel de RRHH con métricas anónimas (sin datos individuales)</li>
          <li>Códigos de activación al instante, sin integración técnica</li>
        </ul>

        <form onSubmit={startCheckout}>
          <label htmlFor="orgName">Nombre de la empresa</label>
          <input
            id="orgName"
            value={orgName}
            onChange={(e) => setOrgName(e.target.value)}
            placeholder="Acme S.L."
            required
          />

          <label htmlFor="adminEmail">Email del responsable</label>
          <input
            id="adminEmail"
            type="email"
            value={adminEmail}
            onChange={(e) => setAdminEmail(e.target.value)}
            placeholder="rrhh@empresa.com"
            required
          />

          <label htmlFor="seats">Plazas: {seats}</label>
          <input
            id="seats"
            type="range"
            min="5"
            max="200"
            step="5"
            value={seats}
            onChange={(e) => setSeats(Number(e.target.value))}
          />

          <div className="metrics-grid" style={{ margin: "14px 0" }}>
            <div className="metric">
              <div className="value">{PRICE_PER_SEAT}€</div>
              <div className="label">por plaza / mes</div>
            </div>
            <div className="metric">
              <div className="value">{monthlyTotal}€</div>
              <div className="label">total / mes</div>
            </div>
          </div>

          {error && <p className="error">{error}</p>}

          <button type="submit" disabled={loading}>
            {loading ? "Redirigiendo..." : "Contratar para mi equipo"}
          </button>
        </form>

        <p className="privacy-note" style={{ marginTop: 16 }}>
          Tras el pago, recibirás acceso inmediato al panel con los códigos de
          activación para tu equipo. Sin permanencia: cancela cuando quieras.
        </p>
      </div>
    </div>
  );
}
