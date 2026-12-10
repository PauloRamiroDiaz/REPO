// Música original de la intro, generada con Web Audio (no usa archivos).
// Un vals lento en re menor con arpegio, bajo, melodía y el rumor de las olas.
const Musica = (() => {
  let ctx = null;
  let maestro = null;
  let temporizador = null;

  // Notas en semitonos respecto a La 440
  const frec = (n) => 440 * Math.pow(2, n / 12);
  const NOTA = { D3: -19, F3: -16, G3: -14, A3: -12, Bb3: -11, C4: -9, D4: -7, E4: -5,
                 F4: -4, G4: -2, A4: 0, Bb4: 1, C5: 3, D5: 5, E5: 7, F5: 8, A2: -24,
                 Bb2: -23, C3: -21, G2: -26, F2: -28 };

  // Progresión: Rem - Sib - Fa - Do - Rem - Solm - La - Rem (un compás de 3/4 cada uno)
  const acordes = [
    ['D3', ['D4', 'F4', 'A4']],
    ['Bb2', ['D4', 'F4', 'Bb4']],
    ['F2', ['C4', 'F4', 'A4']],
    ['C3', ['C4', 'E4', 'G4']],
    ['D3', ['D4', 'F4', 'A4']],
    ['G2', ['D4', 'G4', 'Bb4']],
    ['A2', ['C4', 'E4', 'A4']],
    ['D3', ['D4', 'F4', 'A4']],
  ];

  // Melodía: [nota, tiempo de inicio en negras, duración en negras]
  const melodia = [
    ['A4', 0, 2], ['D5', 2, 1],
    ['F5', 3, 2], ['E5', 5, 1],
    ['C5', 6, 3],
    ['E5', 9, 1.5], ['D5', 10.5, 0.5], ['C5', 11, 1],
    ['D5', 12, 2], ['A4', 14, 1],
    ['Bb4', 15, 1.5], ['A4', 16.5, 0.5], ['G4', 17, 1],
    ['A4', 18, 1], ['C5', 19, 1], ['E5', 20, 1],
    ['D5', 21, 3],
  ];

  const NEGRA = 0.62; // segundos por negra
  const BUCLE = acordes.length * 3 * NEGRA;

  function tono(tipo, f, t, dur, vol, destino, ataque = 0.02) {
    const o = ctx.createOscillator();
    const g = ctx.createGain();
    o.type = tipo;
    o.frequency.value = f;
    g.gain.setValueAtTime(0, t);
    g.gain.linearRampToValueAtTime(vol, t + ataque);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g).connect(destino);
    o.start(t);
    o.stop(t + dur + 0.05);
  }

  function olas() {
    // Ruido rosa filtrado con volumen que sube y baja como el oleaje
    const largo = ctx.sampleRate * 4;
    const buf = ctx.createBuffer(1, largo, ctx.sampleRate);
    const d = buf.getChannelData(0);
    let b = 0;
    for (let i = 0; i < largo; i++) { b = 0.97 * b + 0.03 * (Math.random() * 2 - 1); d[i] = b * 3; }
    const src = ctx.createBufferSource();
    src.buffer = buf;
    src.loop = true;
    const filtro = ctx.createBiquadFilter();
    filtro.type = 'lowpass';
    filtro.frequency.value = 700;
    const g = ctx.createGain();
    g.gain.value = 0.05;
    const lfo = ctx.createOscillator();
    lfo.frequency.value = 0.12;
    const lfoG = ctx.createGain();
    lfoG.gain.value = 0.04;
    lfo.connect(lfoG).connect(g.gain);
    src.connect(filtro).connect(g).connect(maestro);
    src.start();
    lfo.start();
  }

  function programarBucle(t0) {
    acordes.forEach(([bajo, notas], i) => {
      const t = t0 + i * 3 * NEGRA;
      tono('triangle', frec(NOTA[bajo]), t, 3 * NEGRA, 0.16, maestro, 0.05);
      // Arpegio en corcheas: 1-2-3-2-3-2
      [0, 1, 2, 1, 2, 1].forEach((k, j) => {
        tono('sine', frec(NOTA[notas[k]]), t + j * NEGRA / 2, NEGRA * 1.4, 0.05, maestro);
      });
    });
    melodia.forEach(([n, ini, dur]) => {
      const t = t0 + ini * NEGRA;
      tono('triangle', frec(NOTA[n]), t, dur * NEGRA * 1.1, 0.09, maestro, 0.04);
      tono('sine', frec(NOTA[n]) * 2, t, dur * NEGRA * 0.6, 0.015, maestro, 0.04);
    });
  }

  function iniciar() {
    if (ctx) return;
    ctx = new (window.AudioContext || window.webkitAudioContext)();
    maestro = ctx.createGain();
    maestro.gain.setValueAtTime(0, ctx.currentTime);
    maestro.gain.linearRampToValueAtTime(0.8, ctx.currentTime + 3);
    // Pequeño eco para dar sensación de espacio abierto
    const eco = ctx.createDelay();
    eco.delayTime.value = 0.33;
    const ecoG = ctx.createGain();
    ecoG.gain.value = 0.25;
    maestro.connect(ctx.destination);
    maestro.connect(eco).connect(ecoG).connect(ctx.destination);
    ecoG.connect(eco);
    olas();
    let siguiente = ctx.currentTime + 0.3;
    const ciclo = () => {
      while (siguiente < ctx.currentTime + 2) { programarBucle(siguiente); siguiente += BUCLE; }
    };
    ciclo();
    temporizador = setInterval(ciclo, 500);
  }

  function desvanecer(seg = 3) {
    if (!ctx) return;
    maestro.gain.cancelScheduledValues(ctx.currentTime);
    maestro.gain.setValueAtTime(maestro.gain.value, ctx.currentTime);
    maestro.gain.linearRampToValueAtTime(0, ctx.currentTime + seg);
    setTimeout(() => { clearInterval(temporizador); ctx.close(); ctx = null; }, seg * 1000 + 100);
  }

  // Trueno: estallido de ruido grave que retumba y se apaga. 'retraso' en segundos.
  function trueno(retraso = 0, fuerza = 1) {
    if (!ctx) return;
    const t = ctx.currentTime + retraso;
    const largo = ctx.sampleRate * 4;
    const buf = ctx.createBuffer(1, largo, ctx.sampleRate);
    const d = buf.getChannelData(0);
    let b = 0;
    for (let i = 0; i < largo; i++) { b = 0.985 * b + 0.015 * (Math.random() * 2 - 1); d[i] = b * 8; }
    const src = ctx.createBufferSource();
    src.buffer = buf;
    const filtro = ctx.createBiquadFilter();
    filtro.type = 'lowpass';
    filtro.frequency.setValueAtTime(900, t);
    filtro.frequency.exponentialRampToValueAtTime(120, t + 2.5);
    const g = ctx.createGain();
    g.gain.setValueAtTime(0, t);
    g.gain.linearRampToValueAtTime(0.9 * fuerza, t + 0.05);
    g.gain.linearRampToValueAtTime(0.4 * fuerza, t + 0.4);
    g.gain.linearRampToValueAtTime(0.6 * fuerza, t + 0.7);
    g.gain.exponentialRampToValueAtTime(0.001, t + 3.8);
    src.connect(filtro).connect(g).connect(ctx.destination);
    src.start(t);
  }

  return { iniciar, desvanecer, trueno };
})();
