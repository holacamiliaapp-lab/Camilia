import "./globals.css";

export const metadata = {
  title: "Camilia for Teams",
  description: "Panel de administración para organizaciones",
};

export default function RootLayout({ children }) {
  return (
    <html lang="es">
      <body>{children}</body>
    </html>
  );
}
