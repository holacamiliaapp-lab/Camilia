"use client";

// Dashboard interno de crecimiento (solo emails en ADMIN_EMAILS del backend).
// MRR, usuarios, funnel por fuente y lista de espera, vía growth-metrics.
import { useCallback, useEffect, useState } from "react";
import { supabase } from "@/lib/supabase";

async function callGrowthMetrics() {
  const { data: sessionData } = await supabase.auth.getSession();
  const token = sessionData?.session?.access_token;
  if (!token) throw new Error("Sin sesión");

  const response = await fetch(
    `${process.env.NEXT_PUBLIC_SUPABASE_URL}/functions/v1/growth-metrics`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({}),
    }
  );

  const json = await response.json();
  if (!response.ok) throw new Error(json.error || "Error del servidor");
  return json;
}

export default function AdminPage() {
  const [hasSession, setHasSession] = useState(null);
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [metrics, setMetrics] = useState(null);
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(false);

  const loadMetrics = useCallback(async () => {
    setError(null);
    setLoading(true);
    try {
      setMetrics(await callGrowthMetrics());
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => {
      const logged = Boolean(data?.session);
      setHasSession(logged);
      if (logged) loadMetrics();
    });
  }, [loadMetrics]);

  async function handleLogin(event) {
    event.preventDefault();
    setError(null);
    const { error: signInError } = await supabase.auth.signInWithPassword({
      email,
      password,
    });
    if (signInError) {
      setError("Credenciales incorrectas");
      return;
    }
    setHasSession(true);
    loadMetrics();
  }

  if (hasSession === null) {
    return (
      <div className="container">
        <p className="notice">Cargando...</p>
      </div>
    );
  }

  if (!hasSession) {
    return (
      <div className="container">
        <div className="card login-card">
          <div className="brand">
            <div className="brand-logo">🌱</div>
            <div>
              <h1>Camilia Admin</h1>
              <span>Dashboard de crecimiento</span>
            </div>
          </div>
          <form onSubmit={handleLogin}>
            <label htmlFor="email">Email</label>
            <input
              id="email"
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              required
            />
            <label htmlFor="password">Contraseña</label>
            <input
              id="password"
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              required
            />
            {error && <p className="error">{error}</p>}
            <button type="submit">Entrar</button>
          </form>
        </div>
      </div>
    );
  }

  return (
    <div className="container">
      <div className="topbar">
        <div className="brand" style={{ marginBottom: 0 }}>
          <div className="brand-logo">🌱</div>
          <div>
            <h1>Crecimiento Camilia</h1>
            <span>
              {metrics
                ? `Actualizado ${new Date(metrics.generatedAt).toLocaleTimeString("es-ES")}`
                : "Dashboard interno"}
            </span>
          </div>
        </div>
        <button className="secondary small" onClick={loadMetrics} disabled={loading}>
          {loading ? "Cargando..." : "Refrescar"}
        </button>
      </div>

      {error && (
        <div className="card">
          <p className="error">{error}</p>
        </div>
      )}

      {metrics && (
        <>
          <div className="card">
            <h2>Ingresos</h2>
            <div className="metrics-grid">
              <div className="metric">
                <div className="value">{metrics.revenue.mrrEstimate.toLocaleString("es-ES")}€</div>
                <div className="label">MRR estimado</div>
              </div>
              <div className="metric">
                <div className="value">{metrics.revenue.activeSubscriptions}</div>
                <div className="label">suscripciones activas</div>
              </div>
              <div className="metric">
                <div className="value">{metrics.revenue.expiredLast30d}</div>
                <div className="label">expiradas (30d)</div>
              </div>
            </div>
            {Object.keys(metrics.revenue.byProduct).length > 0 && (
              <table style={{ marginTop: 14 }}>
                <thead>
                  <tr>
                    <th>Producto</th>
                    <th>Activas</th>
                  </tr>
                </thead>
                <tbody>
                  {Object.entries(metrics.revenue.byProduct).map(([product, count]) => (
                    <tr key={product}>
                      <td className="code-cell">{product}</td>
                      <td>{count}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </div>

          <div className="card">
            <h2>Usuarios</h2>
            <div className="metrics-grid">
              <div className="metric">
                <div className="value">{metrics.users.total}</div>
                <div className="label">totales</div>
              </div>
              <div className="metric">
                <div className="value">{metrics.users.newLast30d}</div>
                <div className="label">nuevos (30d)</div>
              </div>
              <div className="metric">
                <div className="value">{metrics.users.payingRate}%</div>
                <div className="label">% de pago</div>
              </div>
              <div className="metric">
                <div className="value">{metrics.users.dau}</div>
                <div className="label">DAU</div>
              </div>
              <div className="metric">
                <div className="value">{metrics.users.wau}</div>
                <div className="label">WAU</div>
              </div>
            </div>
          </div>

          <div className="card">
            <h2>Funnel (30 días)</h2>
            <div className="metrics-grid">
              <div className="metric">
                <div className="value">{metrics.funnel.paywallShownLast30d}</div>
                <div className="label">paywalls mostrados</div>
              </div>
              <div className="metric">
                <div className="value">{metrics.funnel.webLeadsLast30d}</div>
                <div className="label">leads web</div>
              </div>
              <div className="metric">
                <div className="value">{metrics.funnel.webLeadsConverted}</div>
                <div className="label">leads convertidos</div>
              </div>
              <div className="metric">
                <div className="value">{metrics.waitlist.coachPlus}</div>
                <div className="label">lista Camilia+</div>
              </div>
              <div className="metric">
                <div className="value">{metrics.waitlist.whoopApi ?? 0}</div>
                <div className="label">lista Whoop API</div>
              </div>
            </div>

            <table style={{ marginTop: 14 }}>
              <thead>
                <tr>
                  <th>Fuente</th>
                  <th>Usuarios</th>
                  <th>Premium</th>
                  <th>Conv.</th>
                </tr>
              </thead>
              <tbody>
                {Object.entries(metrics.funnel.bySource)
                  .sort((a, b) => b[1].users - a[1].users)
                  .map(([source, data]) => (
                    <tr key={source}>
                      <td className="code-cell">{source}</td>
                      <td>{data.users}</td>
                      <td>{data.premium}</td>
                      <td>
                        {data.users > 0
                          ? `${Math.round((data.premium / data.users) * 100)}%`
                          : "—"}
                      </td>
                    </tr>
                  ))}
              </tbody>
            </table>
          </div>
        </>
      )}
    </div>
  );
}
