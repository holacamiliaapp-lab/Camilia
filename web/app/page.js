"use client";

// Página de login del panel B2B.
// El admin entra con el email registrado en organizations.admin_email.
import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { supabase } from "@/lib/supabase";

export default function LoginPage() {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    // Si ya hay sesión, ir directo al panel
    supabase.auth.getSession().then(({ data }) => {
      if (data?.session) router.replace("/dashboard");
    });
  }, [router]);

  async function handleLogin(event) {
    event.preventDefault();
    setError(null);
    setLoading(true);

    const { error: signInError } = await supabase.auth.signInWithPassword({
      email,
      password,
    });

    setLoading(false);

    if (signInError) {
      setError("Credenciales incorrectas. Verifica tu email y contraseña.");
      return;
    }

    router.replace("/dashboard");
  }

  return (
    <div className="container">
      <div className="card login-card">
        <div className="brand">
          <div className="brand-logo">🌱</div>
          <div>
            <h1>Camilia for Teams</h1>
            <span>Panel de administración</span>
          </div>
        </div>

        <form onSubmit={handleLogin}>
          <label htmlFor="email">Email de administrador</label>
          <input
            id="email"
            type="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            placeholder="admin@tuempresa.com"
            required
          />

          <label htmlFor="password">Contraseña</label>
          <input
            id="password"
            type="password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            placeholder="••••••••"
            required
          />

          {error && <p className="error">{error}</p>}

          <button type="submit" disabled={loading}>
            {loading ? "Entrando..." : "Entrar"}
          </button>
        </form>

        <p className="notice">
          ¿Tu empresa aún no tiene cuenta? Escríbenos a teams@camilia.app
        </p>
      </div>
    </div>
  );
}
