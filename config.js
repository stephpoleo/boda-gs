// Configuración de la invitación.
// La llave de Supabase que va aquí es la pública (anon / publishable): está hecha para ir en el navegador.
// Nunca pongas aquí la "service_role" ni la "secret key".
window.BODA_CONFIG = {
  // Supabase → Project Settings → API (o "API Keys")
  supabaseUrl: "",   // ej. "https://abcdefghijkl.supabase.co"
  supabaseKey: "",   // anon public key o publishable key

  // La URL donde quedó publicada la invitación en GitHub Pages, ej. "https://stephpoleo.github.io/boda/"
  siteUrl: "",

  // Video que se reproduce al revelar la fecha
  videoSrc: "video/revelacion.mp4"
};
