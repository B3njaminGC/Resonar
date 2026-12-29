// Los colores salen de lib/theme/theme_presets.dart (una prueba lo controla).
const TEMAS = [
  {"id": "clasico", "nombre": "Clásico", "texto_tema": "Claro, oscuro o AMOLED, con el acento que elijas.", "fondo": "#140c08", "superficie": "#221610", "texto": "#fbeee8", "acento": "#ff7043", "sobre": "#1c0a03", "radio": 16, "letra": "", "manchas": ["#ff7043", "#e64a19", "#ffab40"]},
  {"id": "vintage", "nombre": "Vintage", "texto_tema": "Papel envejecido, tinta marrón y letra con serif.", "fondo": "#f1e4cc", "superficie": "#faf1de", "texto": "#3a2917", "acento": "#a8461f", "sobre": "#fff6e5", "radio": 8, "letra": "serif", "manchas": ["#d9a066", "#b5532a", "#e6c27a"]},
  {"id": "terminal", "nombre": "Terminal", "texto_tema": "Negro y verde fósforo, letra monoespaciada y cuadrícula.", "fondo": "#040a08", "superficie": "#0a1612", "texto": "#b8ffdc", "acento": "#00f59b", "sobre": "#00110a", "radio": 2, "letra": "monospace", "manchas": ["#00f59b", "#00b8d4", "#00f59b"]},
  {"id": "neon", "nombre": "Neón", "texto_tema": "Violeta profundo con magenta y cian, estilo synthwave.", "fondo": "#0e0620", "superficie": "#1a0e33", "texto": "#f5ebff", "acento": "#ff2bd6", "sobre": "#1a0020", "radio": 18, "letra": "", "manchas": ["#ff2bd6", "#22d3ee", "#7c3aed"]},
  {"id": "papel", "nombre": "Papel", "texto_tema": "Blanco y negro, mucho aire y sin animaciones.", "fondo": "#fbfbf8", "superficie": "#ffffff", "texto": "#111111", "acento": "#111111", "sobre": "#ffffff", "radio": 4, "letra": "", "manchas": []},
  {"id": "vinilo", "nombre": "Vinilo 70s", "texto_tema": "Marrones cálidos, naranja y mostaza, formas bien redondas.", "fondo": "#1f130b", "superficie": "#2d1b10", "texto": "#ffe9c9", "acento": "#f28c28", "sobre": "#2a1400", "radio": 28, "letra": "", "manchas": ["#f28c28", "#e0b13a", "#b5441e"]},
  {"id": "oceano", "nombre": "Océano", "texto_tema": "Azules profundos y espuma clara, como olas de fondo.", "fondo": "#061826", "superficie": "#0c2a40", "texto": "#e3f4ff", "acento": "#2ec4f1", "sobre": "#00212e", "radio": 20, "letra": "", "manchas": ["#1e90ff", "#00d4ff", "#1565c0"]},
  {"id": "bosque", "nombre": "Bosque", "texto_tema": "Verdes oscuros y tierra, un tono natural y tranquilo.", "fondo": "#0c1a12", "superficie": "#14291c", "texto": "#e6f2e2", "acento": "#7cc36a", "sobre": "#0b1e0b", "radio": 14, "letra": "", "manchas": ["#4c9f4a", "#8bc34a", "#2e7d32"]},
  {"id": "atardecer", "nombre": "Atardecer", "texto_tema": "Naranja, rosa y violeta como el cielo al final del día.", "fondo": "#1b0f24", "superficie": "#2a1836", "texto": "#ffeef2", "acento": "#ff7a59", "sobre": "#2a0a00", "radio": 22, "letra": "", "manchas": ["#ff7a59", "#ff4f8b", "#9b5de5"]},
  {"id": "cyberpunk", "nombre": "Cyberpunk", "texto_tema": "Negro con amarillo eléctrico y cian, esquinas filosas.", "fondo": "#0a0a0f", "superficie": "#15151f", "texto": "#f2f2f2", "acento": "#fcee0a", "sobre": "#111100", "radio": 0, "letra": "", "manchas": ["#fcee0a", "#00e5ff", "#ff2a6d"]},
  {"id": "sakura", "nombre": "Sakura", "texto_tema": "Rosas claros y blanco, suave y luminoso.", "fondo": "#fff3f6", "superficie": "#ffffff", "texto": "#3d2230", "acento": "#c2255c", "sobre": "#ffffff", "radio": 20, "letra": "", "manchas": ["#ffb7ce", "#ff8fb1", "#ffd6a5"]},
  {"id": "medianoche", "nombre": "Medianoche", "texto_tema": "Casi negro con azul frío, sobrio y descansado para la vista.", "fondo": "#05070d", "superficie": "#0d1220", "texto": "#dde6f5", "acento": "#6ea8ff", "sobre": "#04102a", "radio": 10, "letra": "", "manchas": ["#3d5afe", "#6ea8ff", "#283593"]},
];

const raiz = document.documentElement.style;
const selector = document.getElementById('selector');

function aplicar(tema) {
  const vars = {
    '--fondo': tema.fondo, '--superficie': tema.superficie, '--texto': tema.texto,
    '--acento': tema.acento, '--sobre-acento': tema.sobre, '--radio': tema.radio + 'px',
    '--m1': tema.manchas[0] || 'transparent', '--m2': tema.manchas[1] || 'transparent',
    '--m3': tema.manchas[2] || 'transparent',
  };
  for (const [nombre, valor] of Object.entries(vars)) raiz.setProperty(nombre, valor);
  if (tema.letra) raiz.setProperty('--letra', tema.letra);
  else raiz.removeProperty('--letra');
  document.getElementById('tema-texto').textContent = tema.nombre + ': ' + tema.texto_tema;
  for (const b of selector.children) b.setAttribute('aria-pressed', String(b.dataset.id === tema.id));
}

for (const tema of TEMAS) {
  const boton = document.createElement('button');
  boton.type = 'button';
  boton.dataset.id = tema.id;
  boton.setAttribute('aria-pressed', String(tema.id === 'clasico'));
  const muestra = document.createElement('span');
  muestra.className = 'muestra';
  muestra.setAttribute('aria-hidden', 'true');
  for (const color of [tema.fondo, tema.superficie, tema.acento, tema.texto]) {
    const franja = document.createElement('span');
    franja.style.background = color;
    muestra.append(franja);
  }
  boton.append(muestra, tema.nombre);
  boton.addEventListener('click', () => aplicar(tema));
  selector.append(boton);
}

// Enlace directo al APK de la última versión. Si falla, el botón ya lleva a
// la página de releases.
fetch('https://api.github.com/repos/B3njaminGC/Resonar/releases/latest')
  .then((r) => (r.ok ? r.json() : Promise.reject(r.status)))
  .then((release) => {
    const apk = (release.assets || []).find((a) => a.name.endsWith('.apk'));
    if (!apk) return;
    document.getElementById('descargar').href = apk.browser_download_url;
    const mb = Math.round(apk.size / 1048576);
    document.getElementById('version').textContent =
      `Versión ${release.tag_name}, ${mb} MB. Solo teléfonos arm64. No está en Google Play.`;
  })
  .catch(() => {});
