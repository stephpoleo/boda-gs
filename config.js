// Configuración de la invitación.
// La llave de Supabase que va aquí es la pública (anon / publishable): está hecha para ir en el navegador.
// Nunca pongas aquí la "service_role" ni la "secret key".
window.BODA_CONFIG = {
  // Supabase → Project Settings → API (o "API Keys")
  supabaseUrl: "https://mcqknylvomnsbawhlzgf.supabase.co",   // ej. "https://abcdefghijkl.supabase.co"
  supabaseKey: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1jcWtueWx2b21uc2Jhd2hsemdmIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU5MTE1MDcsImV4cCI6MjExMTQ4NzUwN30.-ggV1cC8ugrdRId_j9Rmcsohp2eCZ20EmL3n6K6bXEE",   // anon public key o publishable key

  // La URL donde quedó publicada la invitación en GitHub Pages, ej. "https://stephpoleo.github.io/boda/"
  siteUrl: "https://stephpoleo.github.io/boda-gs/",

  // Video que se reproduce al revelar la fecha
  videoSrc: "video/revelacion.mp4",

  // Canción de fondo (empieza al abrir el sobre). Si el archivo no existe, no hay música.
  musicSrc: "audio/cancion.mp3"
};
