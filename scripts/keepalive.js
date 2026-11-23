// Consulta Supabase una vez para que el proyecto gratis no se pause por inactividad.
// Lee la URL y la llave pública desde config.js, así que no hace falta configurar secretos.
const fs = require("fs");
const vm = require("vm");

const ctx = { window: {} };
vm.runInNewContext(fs.readFileSync("config.js", "utf8"), ctx);
const { supabaseUrl, supabaseKey } = ctx.window.BODA_CONFIG || {};

if (!supabaseUrl || !supabaseKey) {
  console.log("config.js todavía no tiene Supabase; nada que hacer.");
  process.exit(0);
}

fetch(`${supabaseUrl.replace(/\/$/, "")}/rest/v1/config?select=id&id=eq.1`, {
  headers: { apikey: supabaseKey, Authorization: `Bearer ${supabaseKey}` }
})
  .then(async (res) => {
    console.log(`Supabase respondió ${res.status}`);
    if (!res.ok) {
      console.log(await res.text());
      process.exit(1);
    }
  })
  .catch((err) => {
    console.error("No se pudo contactar a Supabase:", err.message);
    process.exit(1);
  });
