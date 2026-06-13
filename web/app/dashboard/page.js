"use client";

// Panel B2B: plazas, métricas agregadas anónimas y códigos de activación.
// Todos los datos vienen de la edge function org-metrics, que aplica
// k-anonimato (mínimo 5 usuarios) y nunca expone datos individuales.
import { useCallback, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { supabase, callOrgFunction } from "@/lib/supabase";

export default function DashboardPage() {
  const router = useRouter();
  const [organization, setOrganization] = useState(null);
  const [metrics, setMetrics] = useState(null);
  const [metricsNotice, setMetricsNotice] = useState(null);
  const [codes, setCodes] = useState([]);
  const [codeCount, setCodeCount] = useState(5);
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(true);
  const [creating, setCreating] = useState(false);

  const loadAll = useCallback(async () => {
    setError(null);
    try {
      const metricsData = await callOrgFunction({ action: "metrics" });
      setOrganization(metricsData.organization);
      setMetrics(metricsData.metrics);
      setMetricsNotice(metricsData.notice || null);

      const codesData = await callOrgFunction({ action: "list_codes" });
      setCodes(codesData.codes || []);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => {
      if (!data?.session) {
        router.replace("/");
        return;
      }
      loadAll();
    });
  }, [router, loadAll]);

  async function handleCreateCodes(event) {
    event.preventDefault();
    setCreating(true);
    setError(null);
    try {
      await callOrgFunction({ action: "create_codes", count: Number(codeCount) });
      await loadAll();
    } catch (err) {
      setError(err.message);
    } finally {
      setCreating(false);
    }
  }

  async function handleLogout() {
    await supabase.auth.signOut();
    router.replace("/");
  }

  if (loading) {
    return (
      <div className="container">
        <p className="notice">Cargando panel...</p>
      </div>
    );
  }

  return (
    <div className="container">
      <div className="topbar">
        <div className="brand" style={{ marginBottom: 0 }}>
          <div className="brand-logo">🌱</div>
          <div>
            <h1>{organization?.name || "Camilia for Teams"}</h1>
            <span>
              {organization
                ? `${organization.seatsUsed ?? 0} de ${organization.seats} plazas usadas`
                : "Panel de administración"}
            </span>
          </div>
        </div>
        <button className="secondary small" onClick={handleLogout}>
          Cerrar sesión
        </button>
      </div>

      {error && (
        <div className="card">
          <p className="error">{error}</p>
        </div>
      )}

      <div className="card">
        <h2>Bienestar del equipo (últimos 30 días)</h2>
        {metrics ? (
          <div className="metrics-grid">
            <div className="metric">
              <div className="value">{metrics.activeUsersLast30d}</div>
              <div className="label">usuarios activos</div>
            </div>
            <div className="metric">
              <div className="value">{metrics.sessionsCompletedLast30d}</div>
              <div className="label">sesiones completadas</div>
            </div>
            <div className="metric">
              <div className="value">{metrics.cravingsOvercomeLast30d}</div>
              <div className="label">antojos superados</div>
            </div>
          </div>
        ) : (
          <p className="notice">{metricsNotice || "Sin métricas todavía."}</p>
        )}
        <p className="privacy-note">
          Solo se muestran datos agregados y anónimos de 5 o más personas.
          Nunca verás la actividad individual de nadie de tu equipo.
        </p>
      </div>

      <div className="card">
        <div className="toolbar">
          <h2 style={{ marginBottom: 0 }}>Códigos de activación</h2>
          <form onSubmit={handleCreateCodes}>
            <input
              type="number"
              min="1"
              max="50"
              value={codeCount}
              onChange={(e) => setCodeCount(e.target.value)}
              aria-label="Número de códigos"
            />
            <button className="small" type="submit" disabled={creating}>
              {creating ? "Generando..." : "Generar"}
            </button>
          </form>
        </div>

        {codes.length === 0 ? (
          <p className="notice">
            Aún no hay códigos. Genera algunos y compártelos con tu equipo:
            los canjean en la app, en Ajustes → «Tengo un código de empresa».
          </p>
        ) : (
          <table>
            <thead>
              <tr>
                <th>Código</th>
                <th>Estado</th>
                <th>Caduca</th>
              </tr>
            </thead>
            <tbody>
              {codes.map((item) => (
                <tr key={item.code}>
                  <td className="code-cell">{item.code}</td>
                  <td>
                    <span className={`badge ${item.redeemed ? "used" : "free"}`}>
                      {item.redeemed ? "Canjeado" : "Disponible"}
                    </span>
                  </td>
                  <td>
                    {item.expiresAt
                      ? new Date(item.expiresAt).toLocaleDateString("es-ES")
                      : "—"}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
    </div>
  );
}
